// calc_manager_wrapper.cpp
// C++ implementation of the C wrapper for Microsoft Calculator's CalcManager
// Copyright (c) 2024. MIT License.

#include "calc_manager_wrapper.h"

#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <iomanip>
#include <sstream>
#include <memory>
#include <string>
#include <unordered_map>
#include <vector>
#include <codecvt>
#include <locale>

// CalcManager headers
#include <CalculatorManager.h>
#include <CalculatorResource.h>
#include <EngineStrings.h>
#include <ExpressionCommand.h>
#include <ExpressionCommandInterface.h>
#include <ICalcDisplay.h>
#include <UnitConverter.h>
#include "Header Files/CCommand.h"  // For IDC_EQU

// ============================================================================
// Helper: Wide string to UTF-8 conversion
// ============================================================================

static std::string wstring_to_utf8(const std::wstring& wstr) {
    if (wstr.empty()) return std::string();

    std::string result;
    result.reserve(wstr.size() * 3);

    for (size_t i = 0; i < wstr.size(); ++i) {
        uint32_t code_point = static_cast<uint32_t>(wstr[i]);
        // On platforms with 16-bit wchar_t (Windows UTF-16), decode surrogate pairs.
        if constexpr (sizeof(wchar_t) == 2) {
            if (code_point >= 0xD800 && code_point <= 0xDBFF && i + 1 < wstr.size()) {
                uint32_t low = static_cast<uint32_t>(wstr[i + 1]);
                if (low >= 0xDC00 && low <= 0xDFFF) {
                    code_point = 0x10000 + (((code_point - 0xD800) << 10) | (low - 0xDC00));
                    ++i;
                }
            }
        }
        if (code_point <= 0x7F) {
            result.push_back(static_cast<char>(code_point));
        } else if (code_point <= 0x7FF) {
            result.push_back(static_cast<char>(0xC0 | ((code_point >> 6) & 0x1F)));
            result.push_back(static_cast<char>(0x80 | (code_point & 0x3F)));
        } else if (code_point <= 0xFFFF) {
            result.push_back(static_cast<char>(0xE0 | ((code_point >> 12) & 0x0F)));
            result.push_back(static_cast<char>(0x80 | ((code_point >> 6) & 0x3F)));
            result.push_back(static_cast<char>(0x80 | (code_point & 0x3F)));
        } else if (code_point <= 0x10FFFF) {
            result.push_back(static_cast<char>(0xF0 | ((code_point >> 18) & 0x07)));
            result.push_back(static_cast<char>(0x80 | ((code_point >> 12) & 0x3F)));
            result.push_back(static_cast<char>(0x80 | ((code_point >> 6) & 0x3F)));
            result.push_back(static_cast<char>(0x80 | (code_point & 0x3F)));
        }
    }
    return result;
}

static std::wstring utf8_to_wstring(const std::string& str) {
    std::wstring result;
    result.reserve(str.size());

    size_t i = 0;
    while (i < str.size()) {
        unsigned char c = static_cast<unsigned char>(str[i]);
        uint32_t code_point = 0;
        size_t extra_bytes = 0;

        if (c <= 0x7F) {
            code_point = c;
            extra_bytes = 0;
        } else if ((c & 0xE0) == 0xC0) {
            code_point = c & 0x1F;
            extra_bytes = 1;
        } else if ((c & 0xF0) == 0xE0) {
            code_point = c & 0x0F;
            extra_bytes = 2;
        } else if ((c & 0xF8) == 0xF0) {
            code_point = c & 0x07;
            extra_bytes = 3;
        } else {
            ++i;
            continue;
        }

        if (i + extra_bytes >= str.size()) break;

        bool valid = true;
        for (size_t j = 1; j <= extra_bytes; ++j) {
            unsigned char cont = static_cast<unsigned char>(str[i + j]);
            if ((cont & 0xC0) != 0x80) {
                valid = false;
                break;
            }
            code_point = (code_point << 6) | (cont & 0x3F);
        }
        i += extra_bytes + 1;
        if (!valid) continue;

        if constexpr (sizeof(wchar_t) == 2) {
            if (code_point <= 0xFFFF) {
                result.push_back(static_cast<wchar_t>(code_point));
            } else if (code_point <= 0x10FFFF) {
                code_point -= 0x10000;
                result.push_back(static_cast<wchar_t>(0xD800 | (code_point >> 10)));
                result.push_back(static_cast<wchar_t>(0xDC00 | (code_point & 0x3FF)));
            }
        } else {
            result.push_back(static_cast<wchar_t>(code_point));
        }
    }
    return result;
}

static std::string json_escape(const std::string& input) {
    std::string out;
    out.reserve(input.size() + 8);
    for (unsigned char c : input) {
        switch (c) {
            case '\"': out += "\\\""; break;
            case '\\': out += "\\\\"; break;
            case '\b': out += "\\b"; break;
            case '\f': out += "\\f"; break;
            case '\n': out += "\\n"; break;
            case '\r': out += "\\r"; break;
            case '\t': out += "\\t"; break;
            default:
                if (c < 0x20) {
                    char buf[7];
                    std::snprintf(buf, sizeof(buf), "\\u%04x", c);
                    out += buf;
                } else {
                    out.push_back(static_cast<char>(c));
                }
                break;
        }
    }
    return out;
}

static std::string serialize_commands_to_json(
    const std::vector<std::shared_ptr<IExpressionCommand>>& commands) {
    std::string json = "[";
    bool first = true;
    for (const auto& cmd : commands) {
        if (!cmd) continue;
        if (!first) json += ",";
        first = false;

        auto type = cmd->GetCommandType();
        json += "{\"type\":" + std::to_string(static_cast<int>(type));

        switch (type) {
            case CalculationManager::CommandType::UnaryCommand: {
                auto unary = static_cast<IUnaryCommand*>(cmd.get());
                json += ",\"commands\":[";
                const auto& list = unary->GetCommands();
                if (list) {
                    for (size_t i = 0; i < list->size(); ++i) {
                        if (i > 0) json += ",";
                        json += std::to_string((*list)[i]);
                    }
                }
                json += "]";
                break;
            }
            case CalculationManager::CommandType::BinaryCommand: {
                auto binary = static_cast<IBinaryCommand*>(cmd.get());
                json += ",\"command\":" + std::to_string(binary->GetCommand());
                break;
            }
            case CalculationManager::CommandType::OperandCommand: {
                auto opnd = static_cast<IOpndCommand*>(cmd.get());
                json += ",\"commands\":[";
                const auto& list = opnd->GetCommands();
                if (list) {
                    for (size_t i = 0; i < list->size(); ++i) {
                        if (i > 0) json += ",";
                        json += std::to_string((*list)[i]);
                    }
                }
                json += "],\"isNegative\":";
                json += (opnd->IsNegative() ? "true" : "false");
                json += ",\"isDecimal\":";
                json += (opnd->IsDecimalPresent() ? "true" : "false");
                json += ",\"isSciFmt\":";
                json += (opnd->IsSciFmt() ? "true" : "false");
                break;
            }
            case CalculationManager::CommandType::Parentheses: {
                auto paren = static_cast<IParenthesisCommand*>(cmd.get());
                json += ",\"command\":" + std::to_string(paren->GetCommand());
                break;
            }
        }
        json += "}";
    }
    json += "]";
    return json;
}

// Minimal recursive-descent JSON reader for history restoration
namespace {
struct JsonReader {
    const char* src;
    size_t len;
    size_t pos = 0;

    void skipWs() {
        while (pos < len && (src[pos] == ' ' || src[pos] == '\t' || src[pos] == '\n' || src[pos] == '\r')) {
            ++pos;
        }
    }

    bool consume(char expected) {
        skipWs();
        if (pos < len && src[pos] == expected) {
            ++pos;
            return true;
        }
        return false;
    }

    bool peek(char expected) {
        skipWs();
        return pos < len && src[pos] == expected;
    }

    bool parseString(std::string& out) {
        skipWs();
        if (pos >= len || src[pos] != '\"') return false;
        ++pos;
        out.clear();
        while (pos < len) {
            char c = src[pos++];
            if (c == '\"') return true;
            if (c == '\\') {
                if (pos >= len) return false;
                char esc = src[pos++];
                switch (esc) {
                    case '\"': out.push_back('\"'); break;
                    case '\\': out.push_back('\\'); break;
                    case '/': out.push_back('/'); break;
                    case 'b': out.push_back('\b'); break;
                    case 'f': out.push_back('\f'); break;
                    case 'n': out.push_back('\n'); break;
                    case 'r': out.push_back('\r'); break;
                    case 't': out.push_back('\t'); break;
                    case 'u': {
                        if (pos + 4 > len) return false;
                        uint32_t cp = 0;
                        for (int k = 0; k < 4; ++k) {
                            char h = src[pos++];
                            cp <<= 4;
                            if (h >= '0' && h <= '9') cp |= static_cast<uint32_t>(h - '0');
                            else if (h >= 'a' && h <= 'f') cp |= static_cast<uint32_t>(h - 'a' + 10);
                            else if (h >= 'A' && h <= 'F') cp |= static_cast<uint32_t>(h - 'A' + 10);
                            else return false;
                        }
                        if (cp <= 0x7F) {
                            out.push_back(static_cast<char>(cp));
                        } else if (cp <= 0x7FF) {
                            out.push_back(static_cast<char>(0xC0 | ((cp >> 6) & 0x1F)));
                            out.push_back(static_cast<char>(0x80 | (cp & 0x3F)));
                        } else {
                            out.push_back(static_cast<char>(0xE0 | ((cp >> 12) & 0x0F)));
                            out.push_back(static_cast<char>(0x80 | ((cp >> 6) & 0x3F)));
                            out.push_back(static_cast<char>(0x80 | (cp & 0x3F)));
                        }
                        break;
                    }
                    default: out.push_back(esc); break;
                }
            } else {
                out.push_back(c);
            }
        }
        return false;
    }

    bool parseInt(int& out) {
        skipWs();
        if (pos >= len) return false;
        bool neg = false;
        if (src[pos] == '-') {
            neg = true;
            ++pos;
        }
        if (pos >= len || src[pos] < '0' || src[pos] > '9') return false;
        int64_t val = 0;
        while (pos < len && src[pos] >= '0' && src[pos] <= '9') {
            val = val * 10 + (src[pos] - '0');
            ++pos;
        }
        out = static_cast<int>(neg ? -val : val);
        return true;
    }

    bool parseDouble(double& out) {
        skipWs();
        if (pos >= len) return false;
        const char* start = src + pos;
        char* end = nullptr;
        double val = std::strtod(start, &end);
        if (end == start) return false;
        pos = static_cast<size_t>(end - src);
        out = val;
        return true;
    }

    bool parseBool(bool& out) {
        skipWs();
        if (pos + 4 <= len && std::strncmp(src + pos, "true", 4) == 0) {
            pos += 4;
            out = true;
            return true;
        }
        if (pos + 5 <= len && std::strncmp(src + pos, "false", 5) == 0) {
            pos += 5;
            out = false;
            return true;
        }
        return false;
    }

    bool skipValue() {
        skipWs();
        if (pos >= len) return false;
        char c = src[pos];
        if (c == '\"') {
            std::string dummy;
            return parseString(dummy);
        }
        if (c == '[') {
            ++pos;
            if (consume(']')) return true;
            do {
                if (!skipValue()) return false;
            } while (consume(','));
            return consume(']');
        }
        if (c == '{') {
            ++pos;
            if (consume('}')) return true;
            do {
                std::string k;
                if (!parseString(k) || !consume(':') || !skipValue()) return false;
            } while (consume(','));
            return consume('}');
        }
        if (c == 't' || c == 'f') {
            bool b = false;
            return parseBool(b);
        }
        if (c == 'n' && pos + 4 <= len && std::strncmp(src + pos, "null", 4) == 0) {
            pos += 4;
            return true;
        }
        while (pos < len && (src[pos] == '-' || src[pos] == '+' || src[pos] == '.' ||
                             src[pos] == 'e' || src[pos] == 'E' || (src[pos] >= '0' && src[pos] <= '9'))) {
            ++pos;
        }
        return true;
    }

    bool parseIntArray(std::vector<int>& out) {
        out.clear();
        if (!consume('[')) return false;
        if (consume(']')) return true;
        do {
            int v = 0;
            if (!parseInt(v)) return false;
            out.push_back(v);
        } while (consume(','));
        return consume(']');
    }

    bool parseCommand(std::shared_ptr<IExpressionCommand>& out) {
        if (!consume('{')) return false;
        int type = -1;
        int singleCmd = 0;
        std::vector<int> cmdList;
        bool isNegative = false;
        bool isDecimal = false;
        bool isSciFmt = false;

        if (!consume('}')) {
            do {
                std::string key;
                if (!parseString(key) || !consume(':')) return false;
                if (key == "type") {
                    if (!parseInt(type)) return false;
                } else if (key == "command") {
                    if (!parseInt(singleCmd)) return false;
                } else if (key == "commands") {
                    if (!parseIntArray(cmdList)) return false;
                } else if (key == "isNegative") {
                    if (!parseBool(isNegative)) return false;
                } else if (key == "isDecimal") {
                    if (!parseBool(isDecimal)) return false;
                } else if (key == "isSciFmt") {
                    if (!parseBool(isSciFmt)) return false;
                } else {
                    if (!skipValue()) return false;
                }
            } while (consume(','));
            if (!consume('}')) return false;
        }

        switch (static_cast<CalculationManager::CommandType>(type)) {
            case CalculationManager::CommandType::UnaryCommand: {
                if (cmdList.size() >= 2) {
                    out = std::make_shared<CUnaryCommand>(cmdList[0], cmdList[1]);
                } else if (cmdList.size() == 1) {
                    out = std::make_shared<CUnaryCommand>(cmdList[0]);
                } else {
                    out = std::make_shared<CUnaryCommand>(singleCmd);
                }
                return true;
            }
            case CalculationManager::CommandType::BinaryCommand:
                out = std::make_shared<CBinaryCommand>(singleCmd);
                return true;
            case CalculationManager::CommandType::OperandCommand: {
                auto spCmds = std::make_shared<std::vector<int>>(std::move(cmdList));
                out = std::make_shared<COpndCommand>(spCmds, isNegative, isDecimal, isSciFmt);
                return true;
            }
            case CalculationManager::CommandType::Parentheses:
                out = std::make_shared<CParentheses>(singleCmd);
                return true;
            default:
                return false;
        }
    }

    bool parseHistoryItem(std::shared_ptr<CalculationManager::HISTORYITEM>& out) {
        if (!consume('{')) return false;
        auto item = std::make_shared<CalculationManager::HISTORYITEM>();
        item->historyItemVector.spTokens = std::make_shared<std::vector<std::pair<std::wstring, int>>>();
        item->historyItemVector.spCommands = std::make_shared<std::vector<std::shared_ptr<IExpressionCommand>>>();

        if (!consume('}')) {
            do {
                std::string key;
                if (!parseString(key) || !consume(':')) return false;
                if (key == "expression") {
                    std::string expr;
                    if (!parseString(expr)) return false;
                    item->historyItemVector.expression = utf8_to_wstring(expr);
                } else if (key == "result") {
                    std::string res;
                    if (!parseString(res)) return false;
                    item->historyItemVector.result = utf8_to_wstring(res);
                } else if (key == "tokens") {
                    if (!consume('[')) return false;
                    if (!consume(']')) {
                        do {
                            if (!consume('[')) return false;
                            std::string tokText;
                            int cmdIdx = -1;
                            if (!parseString(tokText) || !consume(',') || !parseInt(cmdIdx) || !consume(']')) {
                                return false;
                            }
                            item->historyItemVector.spTokens->emplace_back(utf8_to_wstring(tokText), cmdIdx);
                        } while (consume(','));
                        if (!consume(']')) return false;
                    }
                } else if (key == "commands") {
                    if (!consume('[')) return false;
                    if (!consume(']')) {
                        do {
                            std::shared_ptr<IExpressionCommand> cmd;
                            if (!parseCommand(cmd)) return false;
                            item->historyItemVector.spCommands->push_back(std::move(cmd));
                        } while (consume(','));
                        if (!consume(']')) return false;
                    }
                } else {
                    if (!skipValue()) return false;
                }
            } while (consume(','));
            if (!consume('}')) return false;
        }

        out = std::move(item);
        return true;
    }
};
}  // namespace

static int copy_to_buffer(const std::string& str, char* buffer, int buffer_size) {
    int len = static_cast<int>(str.length());
    // Allow querying required byte length (excluding null terminator)
    if (!buffer || buffer_size == 0) {
        return buffer_size < 0 ? -1 : len;
    }
    if (buffer_size < 0) return -1;

    if (len >= buffer_size) {
        // Truncate safely on a UTF-8 code-point boundary so we never split a multibyte char
        int copy_len = buffer_size - 1;
        while (copy_len > 0 && (static_cast<unsigned char>(str[copy_len]) & 0xC0) == 0x80) {
            --copy_len;
        }
        std::memcpy(buffer, str.c_str(), copy_len);
        buffer[copy_len] = '\0';
        return copy_len;
    }

    std::memcpy(buffer, str.c_str(), len + 1);
    return len;
}

static bool is_valid_replay_command(int command) {
    return (command >= CMD_0 && command <= CMD_F) ||
           (command >= CMD_AND && command <= CMD_POWER) ||
           (command >= CMD_LOGBASEY && command <= CMD_NOR) ||
           command == CMD_RSHL ||
           command == CMD_NEGATE ||
           command == CMD_DECIMAL ||
           (command >= CMD_CHOP && command <= CMD_PERCENT) ||
           command == CMD_EXP ||
           command == CMD_OPENP ||
           command == CMD_CLOSEP ||
           (command >= CMD_ASIN && command <= CMD_ATANH) ||
           (command >= CMD_SEC && command <= CMD_RORC) ||
           command == CMD_DEGREES ||
           command == CMD_PI ||
           command == CMD_EULER ||
           command == CMD_INV;
}

// ============================================================================
// Resource Provider Implementation
// ============================================================================

class ResourceProviderImpl : public CalculationManager::IResourceProvider {
public:
    std::wstring decimalSeparator = L".";
    std::wstring thousandSeparator = L",";
    std::wstring grouping = L"3;0";

    std::wstring GetCEngineString(std::wstring_view id) override {
        // Locale-specific strings
        if (id == L"sDecimal") return decimalSeparator;
        if (id == L"sThousand") return thousandSeparator;
        if (id == L"sGrouping") return grouping;

        // Engine strings mapping
        static const std::unordered_map<std::wstring_view, std::wstring> engineStrings = {
            {SIDS_PLUS_MINUS, L"\u00B1"},
            {SIDS_CLEAR, L"C"},
            {SIDS_CE, L"CE"},
            {SIDS_BACKSPACE, L"\u232B"},
            {SIDS_DECIMAL_SEPARATOR, L"."},
            {SIDS_EMPTY_STRING, L""},
            {SIDS_AND, L"AND"},
            {SIDS_OR, L"OR"},
            {SIDS_XOR, L"XOR"},
            {SIDS_LSH, L"Lsh"},
            {SIDS_RSH, L"Rsh"},
            {SIDS_DIVIDE, L"\u00F7"},
            {SIDS_MULTIPLY, L"\u00D7"},
            {SIDS_PLUS, L"+"},
            {SIDS_MINUS, L"-"},
            {SIDS_MOD, L"Mod"},
            {SIDS_YROOT, L"yroot"},
            {SIDS_POW_HAT, L"^"},
            {SIDS_INT, L"int"},
            {SIDS_ROL, L"rol"},
            {SIDS_ROR, L"ror"},
            {SIDS_NOT, L"NOT"},
            {SIDS_SIN, L"sin"},
            {SIDS_COS, L"cos"},
            {SIDS_TAN, L"tan"},
            {SIDS_SINH, L"sinh"},
            {SIDS_COSH, L"cosh"},
            {SIDS_TANH, L"tanh"},
            {SIDS_LN, L"ln"},
            {SIDS_LOG, L"log"},
            {SIDS_SQRT, L"\u221A"},
            {SIDS_XPOW2, L"sqr"},
            {SIDS_XPOW3, L"cube"},
            {SIDS_NFACTORIAL, L"fact"},
            {SIDS_FACT, L"fact"},
            {SIDS_RECIPROCAL, L"1/"},
            {SIDS_RECIPROC, L"1/"},
            {SIDS_DMS, L"dms"},
            {SIDS_DEGREES, L"degrees"},
            {SIDS_CUBEROOT, L"\u221B"},
            {SIDS_SQR, L"sqr"},
            {SIDS_CUBE, L"cube"},
            {SIDS_CUBERT, L"\u221B"},
            {SIDS_POWTEN, L"10^"},
            {SIDS_PERCENT, L"%"},
            {SIDS_SCIENTIFIC_NOTATION, L"e"},
            {SIDS_PI, L"\u03C0"},
            {SIDS_EQUAL, L"="},
            {SIDS_MC, L"MC"},
            {SIDS_MR, L"MR"},
            {SIDS_MS, L"MS"},
            {SIDS_MPLUS, L"M+"},
            {SIDS_MMINUS, L"M-"},
            {SIDS_EXP, L"exp"},
            {SIDS_OPEN_PAREN, L"("},
            {SIDS_CLOSE_PAREN, L")"},
            {SIDS_0, L"0"},
            {SIDS_1, L"1"},
            {SIDS_2, L"2"},
            {SIDS_3, L"3"},
            {SIDS_4, L"4"},
            {SIDS_5, L"5"},
            {SIDS_6, L"6"},
            {SIDS_7, L"7"},
            {SIDS_8, L"8"},
            {SIDS_9, L"9"},
            {SIDS_A, L"A"},
            {SIDS_B, L"B"},
            {SIDS_C, L"C"},
            {SIDS_D, L"D"},
            {SIDS_E, L"E"},
            {SIDS_F, L"F"},
            {SIDS_FRAC, L"frac"},
            {SIDS_NEGATE, L"negate"},
            {SIDS_DIVIDEBYZERO, L"Cannot divide by zero"},
            {SIDS_DOMAIN, L"Invalid input"},
            {SIDS_UNDEFINED, L"Result is undefined"},
            {SIDS_POS_INFINITY, L"Positive infinity"},
            {SIDS_NEG_INFINITY, L"Negative infinity"},
            {SIDS_ABORTED, L"Aborted"},
            {SIDS_NOMEM, L"Out of memory"},
            {SIDS_TOOMANY, L"Too many"},
            {SIDS_OVERFLOW, L"Overflow"},
            {SIDS_NORESULT, L"No result"},
            {SIDS_INSUFFICIENT_DATA, L"Insufficient data"},
            // Trig functions by angle mode
            {SIDS_SIND, L"sin"},
            {SIDS_COSD, L"cos"},
            {SIDS_TAND, L"tan"},
            {SIDS_ASIND, L"asin"},
            {SIDS_ACOSD, L"acos"},
            {SIDS_ATAND, L"atan"},
            {SIDS_SINR, L"sin"},
            {SIDS_COSR, L"cos"},
            {SIDS_TANR, L"tan"},
            {SIDS_ASINR, L"asin"},
            {SIDS_ACOSR, L"acos"},
            {SIDS_ATANR, L"atan"},
            {SIDS_SING, L"sin"},
            {SIDS_COSG, L"cos"},
            {SIDS_TANG, L"tan"},
            {SIDS_ASING, L"asin"},
            {SIDS_ACOSG, L"acos"},
            {SIDS_ATANG, L"atan"},
            // Hyperbolic
            {SIDS_ASINH, L"asinh"},
            {SIDS_ACOSH, L"acosh"},
            {SIDS_ATANH, L"atanh"},
            {SIDS_POWE, L"e^"},
            {SIDS_POWTEN2, L"10^"},
            {SIDS_SQRT2, L"\u221A"},
            {SIDS_RSH2, L"Rsh"},
            {SIDS_TWOPOWX, L"2^"},
            {SIDS_ABS, L"abs"},
            {SIDS_FLOOR, L"floor"},
            {SIDS_CEIL, L"ceil"},
            {SIDS_NAND, L"NAND"},
            {SIDS_NOR, L"NOR"},
            {SIDS_PROGRAMMER_MOD, L"%"},
            {SIDS_ERR_UNK_CH, L"Unknown character"},
            {SIDS_ERR_UNK_FN, L"Unknown function"},
            {SIDS_ERR_UNEX_NUM, L"Unexpected number"},
            {SIDS_ERR_UNEX_CH, L"Unexpected character"},
            {SIDS_ERR_UNEX_SZ, L"Unexpected end of input"},
            {SIDS_ERR_MISMATCH_CLOSE, L"Mismatched closing parenthesis"},
            {SIDS_ERR_UNEX_END, L"Unexpected end of expression"},
            {SIDS_ERR_SG_INV_ERROR, L"Invalid input"},
            {SIDS_ERR_INPUT_OVERFLOW, L"Input overflow"},
            {SIDS_ERR_OUTPUT_OVERFLOW, L"Output overflow"},
            // Sec, Csc, Cot by angle mode
            {SIDS_SECD, L"sec"},
            {SIDS_ASECD, L"asec"},
            {SIDS_CSCD, L"csc"},
            {SIDS_ACSCD, L"acsc"},
            {SIDS_COTD, L"cot"},
            {SIDS_ACOTD, L"acot"},
            {SIDS_SECR, L"sec"},
            {SIDS_ASECR, L"asec"},
            {SIDS_CSCR, L"csc"},
            {SIDS_ACSCR, L"acsc"},
            {SIDS_COTR, L"cot"},
            {SIDS_ACOTR, L"acot"},
            {SIDS_SECG, L"sec"},
            {SIDS_ASECG, L"asec"},
            {SIDS_CSCG, L"csc"},
            {SIDS_ACSCG, L"acsc"},
            {SIDS_COTG, L"cot"},
            {SIDS_ACOTG, L"acot"},
            {SIDS_SECH, L"sech"},
            {SIDS_ASECH, L"asech"},
            {SIDS_CSCH, L"csch"},
            {SIDS_ACSCH, L"acsch"},
            {SIDS_COTH, L"coth"},
            {SIDS_ACOTH, L"acoth"},
            {SIDS_LOGBASEY, L"log"},
        };

        auto it = engineStrings.find(id);
        if (it != engineStrings.end()) {
            return it->second;
        }

        return L"";
    }
};

struct CalculatorInstance;

// ============================================================================
// Calculator Display Implementation with Callbacks
// ============================================================================

class CalcDisplayImpl : public ICalcDisplay {
public:
    std::wstring primaryDisplay;
    std::wstring expression;
    std::vector<std::pair<std::wstring, int>> expressionTokens;
    bool hasError = false;
    unsigned int parenthesisCount = 0;
    std::vector<std::wstring> memorizedNumbers;

    // Callback pointers and user data
    CalculatorInstance* parentInstance = nullptr;

    // Method declarations - implementations are after CalculatorInstance definition
    void SetPrimaryDisplay(const std::wstring& displayString, bool isError) override;
    void SetIsInError(bool isInError) override;
    void SetExpressionDisplay(
        _Inout_ std::shared_ptr<std::vector<std::pair<std::wstring, int>>> const& tokens,
        _Inout_ std::shared_ptr<std::vector<std::shared_ptr<IExpressionCommand>>> const& commands) override;
    void SetParenthesisNumber(unsigned int count) override;
    void OnNoRightParenAdded() override;
    void MaxDigitsReached() override;
    void BinaryOperatorReceived() override;
    void OnHistoryItemAdded(unsigned int addedItemIndex) override;
    void SetMemorizedNumbers(const std::vector<std::wstring>& memorizedNums) override;
    void MemoryItemChanged(unsigned int indexOfMemory) override;
    void InputChanged() override;
};

// ============================================================================
// Calculator Instance Structure
// ============================================================================

struct CalculatorInstance {
    std::unique_ptr<CalculationManager::CalculatorManager> manager;
    std::unique_ptr<ResourceProviderImpl> resourceProvider;
    std::unique_ptr<CalcDisplayImpl> display;
    CalcMode currentMode = CALC_MODE_STANDARD;
    CalcRadixType currentRadix = CALC_RADIX_DECIMAL;
    CalcAngleType currentAngleType = CALC_ANGLE_DEGREES;
    CalcWordType currentWordType = CALC_WORD_QWORD;
    uint64_t carryFlag = 0;
    bool isInHistoryLoadMode = false;  // Track history item load mode

    // Callback user data
    void* callbackUserData = nullptr;

    // ICalcDisplay callbacks
    CalcDisplaySetPrimaryDisplayCallback onSetPrimaryDisplay = nullptr;
    CalcDisplaySetIsInErrorCallback onSetIsInError = nullptr;
    CalcDisplaySetExpressionCallback onSetExpression = nullptr;
    CalcDisplaySetExpressionTokensCallback onSetExpressionTokens = nullptr;
    CalcDisplaySetParenthesisCallback onSetParenthesis = nullptr;
    CalcDisplayOnNoRightParenAddedCallback onNoRightParenAdded = nullptr;
    CalcDisplayMaxDigitsReachedCallback onMaxDigitsReached = nullptr;
    CalcDisplayBinaryOperatorReceivedCallback onBinaryOperatorReceived = nullptr;
    CalcDisplayOnHistoryItemAddedCallback onHistoryItemAdded = nullptr;
    CalcDisplaySetMemorizedNumbersCallback onSetMemorizedNumbers = nullptr;
    CalcDisplayMemoryItemChangedCallback onMemoryItemChanged = nullptr;
    CalcDisplayInputChangedCallback onInputChanged = nullptr;
};

void CalcDisplayImpl::SetPrimaryDisplay(const std::wstring& displayString, bool isError) {
    primaryDisplay = displayString;
    hasError = isError;

    // Invoke callback if registered
    if (parentInstance && parentInstance->onSetPrimaryDisplay) {
        std::string utf8 = wstring_to_utf8(displayString);
        parentInstance->onSetPrimaryDisplay(utf8.c_str(), isError ? 1 : 0, parentInstance->callbackUserData);
    }
}

void CalcDisplayImpl::SetIsInError(bool isInError) {
    hasError = isInError;

    // Invoke callback if registered
    if (parentInstance && parentInstance->onSetIsInError) {
        parentInstance->onSetIsInError(isInError ? 1 : 0, parentInstance->callbackUserData);
    }
}

static std::string serialize_expression_tokens_to_json(
    const std::vector<std::pair<std::wstring, int>>& tokens) {
    std::string json = "[";
    for (size_t i = 0; i < tokens.size(); ++i) {
        if (i > 0) json += ",";
        json += "{\"text\":\"" + json_escape(wstring_to_utf8(tokens[i].first)) +
                "\",\"commandIndex\":" + std::to_string(tokens[i].second) + "}";
    }
    json += "]";
    return json;
}

void CalcDisplayImpl::SetExpressionDisplay(
    _Inout_ std::shared_ptr<std::vector<std::pair<std::wstring, int>>> const& tokens,
    _Inout_ std::shared_ptr<std::vector<std::shared_ptr<IExpressionCommand>>> const& /*commands*/) {
    expression.clear();
    expressionTokens.clear();
    if (tokens) {
        expressionTokens = *tokens;
        for (const auto& token : *tokens) {
            expression += token.first;
            expression += L" ";
        }
    }

    // Invoke callback if registered
    if (parentInstance && parentInstance->onSetExpression) {
        std::string utf8 = wstring_to_utf8(expression);
        parentInstance->onSetExpression(utf8.c_str(), parentInstance->callbackUserData);
    }
    if (parentInstance && parentInstance->onSetExpressionTokens) {
        std::string json = serialize_expression_tokens_to_json(expressionTokens);
        parentInstance->onSetExpressionTokens(json.c_str(), parentInstance->callbackUserData);
    }
}

void CalcDisplayImpl::SetParenthesisNumber(unsigned int count) {
    parenthesisCount = count;

    // Invoke callback if registered
    if (parentInstance && parentInstance->onSetParenthesis) {
        parentInstance->onSetParenthesis(count, parentInstance->callbackUserData);
    }
}

void CalcDisplayImpl::OnNoRightParenAdded() {
    if (parentInstance && parentInstance->onNoRightParenAdded) {
        parentInstance->onNoRightParenAdded(parentInstance->callbackUserData);
    }
}

void CalcDisplayImpl::MaxDigitsReached() {
    if (parentInstance && parentInstance->onMaxDigitsReached) {
        parentInstance->onMaxDigitsReached(parentInstance->callbackUserData);
    }
}

void CalcDisplayImpl::BinaryOperatorReceived() {
    if (parentInstance && parentInstance->onBinaryOperatorReceived) {
        parentInstance->onBinaryOperatorReceived(parentInstance->callbackUserData);
    }
}

void CalcDisplayImpl::OnHistoryItemAdded(unsigned int addedItemIndex) {
    if (parentInstance && parentInstance->onHistoryItemAdded) {
        parentInstance->onHistoryItemAdded(addedItemIndex, parentInstance->callbackUserData);
    }
}

void CalcDisplayImpl::SetMemorizedNumbers(const std::vector<std::wstring>& memorizedNums) {
    memorizedNumbers = memorizedNums;

    // Invoke callback if registered (send as JSON array)
    if (parentInstance && parentInstance->onSetMemorizedNumbers) {
        std::string json = "[";
        for (size_t i = 0; i < memorizedNums.size(); i++) {
            if (i > 0) json += ",";
            json += "\"" + json_escape(wstring_to_utf8(memorizedNums[i])) + "\"";
        }
        json += "]";
        parentInstance->onSetMemorizedNumbers(json.c_str(), parentInstance->callbackUserData);
    }
}

void CalcDisplayImpl::MemoryItemChanged(unsigned int indexOfMemory) {
    if (parentInstance && parentInstance->onMemoryItemChanged) {
        parentInstance->onMemoryItemChanged(indexOfMemory, parentInstance->callbackUserData);
    }
}

void CalcDisplayImpl::InputChanged() {
    if (parentInstance && parentInstance->onInputChanged) {
        parentInstance->onInputChanged(parentInstance->callbackUserData);
    }
}

// ============================================================================
// Calculator Instance Functions Implementation
// ============================================================================

CalculatorInstance* calculator_create(void) {
    auto instance = new CalculatorInstance();
    instance->resourceProvider = std::make_unique<ResourceProviderImpl>();
    instance->display = std::make_unique<CalcDisplayImpl>();
    instance->display->parentInstance = instance;  // Set parent pointer for callbacks
    instance->manager = std::make_unique<CalculationManager::CalculatorManager>(
        instance->display.get(), instance->resourceProvider.get());
    instance->manager->SetStandardMode();
    instance->currentMode = CALC_MODE_STANDARD;
    return instance;
}

void calculator_destroy(CalculatorInstance* instance) {
    delete instance;
}

void calculator_set_standard_mode(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        instance->manager->SetStandardMode();
        instance->currentMode = CALC_MODE_STANDARD;
        instance->currentRadix = CALC_RADIX_DECIMAL;
    }
}

void calculator_set_scientific_mode(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        instance->manager->SetScientificMode();
        instance->currentMode = CALC_MODE_SCIENTIFIC;
        instance->currentRadix = CALC_RADIX_DECIMAL;
    }
}

void calculator_set_programmer_mode(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        instance->manager->SetProgrammerMode();
        instance->currentMode = CALC_MODE_PROGRAMMER;
        instance->currentRadix = CALC_RADIX_DECIMAL;
    }
}

int calculator_get_current_mode(CalculatorInstance* instance) {
    if (instance) {
        return static_cast<int>(instance->currentMode);
    }
    return CALC_MODE_STANDARD;
}

void calculator_send_command(CalculatorInstance* instance, CalculatorCommand command) {
    if (!instance || !instance->manager) return;

    // If we're in history load mode, clear the flag and sync with manager
    if (instance->isInHistoryLoadMode) {
        instance->isInHistoryLoadMode = false;
        instance->manager->SetInHistoryItemLoadMode(false);
    }

    // Track state changes via commands
    switch (command) {
        case CMD_QWORD:
            instance->currentWordType = CALC_WORD_QWORD;
            break;
        case CMD_DWORD:
            instance->currentWordType = CALC_WORD_DWORD;
            break;
        case CMD_WORD:
            instance->currentWordType = CALC_WORD_WORD;
            break;
        case CMD_BYTE:
            instance->currentWordType = CALC_WORD_BYTE;
            break;
        case CMD_DEG:
            instance->currentAngleType = CALC_ANGLE_DEGREES;
            break;
        case CMD_RAD:
            instance->currentAngleType = CALC_ANGLE_RADIANS;
            break;
        case CMD_GRAD:
            instance->currentAngleType = CALC_ANGLE_GRADIANS;
            break;
        case CMD_HEX:
            instance->currentRadix = CALC_RADIX_HEX;
            break;
        case CMD_DEC:
            instance->currentRadix = CALC_RADIX_DECIMAL;
            break;
        case CMD_OCT:
            instance->currentRadix = CALC_RADIX_OCTAL;
            break;
        case CMD_BIN:
            instance->currentRadix = CALC_RADIX_BINARY;
            break;
        case static_cast<CalculatorCommand>(CalculationManager::Command::ModeBasic):
            instance->currentMode = CALC_MODE_STANDARD;
            instance->currentRadix = CALC_RADIX_DECIMAL;
            break;
        case static_cast<CalculatorCommand>(CalculationManager::Command::ModeScientific):
            instance->currentMode = CALC_MODE_SCIENTIFIC;
            instance->currentRadix = CALC_RADIX_DECIMAL;
            break;
        case static_cast<CalculatorCommand>(CalculationManager::Command::ModeProgrammer):
            instance->currentMode = CALC_MODE_PROGRAMMER;
            instance->currentRadix = CALC_RADIX_DECIMAL;
            break;
        default:
            break;
    }

    instance->manager->SendCommand(static_cast<CalculationManager::Command>(command));
}

int calculator_get_primary_display(CalculatorInstance* instance, char* buffer, int buffer_size) {
    if (!instance || !instance->display) return -1;

    std::string utf8 = wstring_to_utf8(instance->display->primaryDisplay);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

int calculator_get_expression(CalculatorInstance* instance, char* buffer, int buffer_size) {
    if (!instance || !instance->display) return -1;

    std::string utf8 = wstring_to_utf8(instance->display->expression);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

int calculator_get_expression_tokens_json(CalculatorInstance* instance, char* buffer, int buffer_size) {
    if (!instance || !instance->display) return -1;

    std::string json = serialize_expression_tokens_to_json(instance->display->expressionTokens);
    return copy_to_buffer(json, buffer, buffer_size);
}

int calculator_has_error(CalculatorInstance* instance) {
    if (instance && instance->display) {
        return instance->display->hasError ? 1 : 0;
    }
    return 0;
}

void calculator_reset(CalculatorInstance* instance, int clear_memory) {
    if (instance && instance->manager) {
        instance->manager->Reset(clear_memory != 0);
        // CalculatorManager::Reset() restores Standard mode, Decimal radix, DEG angle mode, and QWORD width
        instance->currentMode = CALC_MODE_STANDARD;
        instance->currentRadix = CALC_RADIX_DECIMAL;
        instance->currentAngleType = CALC_ANGLE_DEGREES;
        instance->currentWordType = CALC_WORD_QWORD;
        instance->carryFlag = 0;
        instance->isInHistoryLoadMode = false;
        instance->manager->SetInHistoryItemLoadMode(false);
    }
}

int calculator_is_input_empty(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        return instance->manager->IsInputEmpty() ? 1 : 0;
    }
    return 1;
}

int calculator_is_engine_recording(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        return instance->manager->IsEngineRecording() ? 1 : 0;
    }
    return 0;
}

void calculator_set_precision(CalculatorInstance* instance, int32_t precision) {
    if (instance && instance->manager && precision > 0) {
        instance->manager->SetPrecision(precision);
        instance->manager->UpdateMaxIntDigits();
    }
}

int calculator_get_decimal_separator(CalculatorInstance* instance, char* buffer, int buffer_size) {
    if (!instance || !instance->manager) return -1;
    std::wstring sep(1, instance->manager->DecimalSeparator());
    std::string utf8 = wstring_to_utf8(sep);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

void calculator_display_paste_error(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        instance->manager->DisplayPasteError();
    }
}

void calculator_set_locale_settings(
    CalculatorInstance* instance,
    const char* decimal_separator,
    const char* thousand_separator,
    const char* grouping) {
    if (!instance || !instance->resourceProvider || !instance->manager) return;

    if (decimal_separator && decimal_separator[0] != '\0') {
        instance->resourceProvider->decimalSeparator = utf8_to_wstring(decimal_separator);
    }
    if (thousand_separator) {
        instance->resourceProvider->thousandSeparator = utf8_to_wstring(thousand_separator);
    }
    if (grouping && grouping[0] != '\0') {
        instance->resourceProvider->grouping = utf8_to_wstring(grouping);
    }

    instance->manager->SettingsChanged();
}

int calculator_get_display_commands_snapshot(CalculatorInstance* instance, char* buffer, int buffer_size) {
    if (!instance || !instance->manager) return -1;

    auto commands = instance->manager->GetDisplayCommandsSnapshot();
    std::string json = serialize_commands_to_json(commands);
    return copy_to_buffer(json, buffer, buffer_size);
}

// ============================================================================
// Programmer Mode Functions Implementation
// ============================================================================

void calculator_set_radix(CalculatorInstance* instance, CalcRadixType radix) {
    if (!instance || !instance->manager) return;

    ::RadixType engineRadix;
    switch (radix) {
        case CALC_RADIX_HEX:     engineRadix = ::RadixType::Hex; break;
        case CALC_RADIX_DECIMAL: engineRadix = ::RadixType::Decimal; break;
        case CALC_RADIX_OCTAL:   engineRadix = ::RadixType::Octal; break;
        case CALC_RADIX_BINARY:  engineRadix = ::RadixType::Binary; break;
        default:                 engineRadix = ::RadixType::Decimal; break;
    }

    instance->manager->SetRadix(engineRadix);
    instance->currentRadix = radix;
}

int calculator_get_radix(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        switch (instance->manager->GetCurrentRadix()) {
            case 16: return CALC_RADIX_HEX;
            case 10: return CALC_RADIX_DECIMAL;
            case 8:  return CALC_RADIX_OCTAL;
            case 2:  return CALC_RADIX_BINARY;
            default: return instance->currentRadix;
        }
    }
    return CALC_RADIX_DECIMAL;
}

static int get_result_for_radix(CalculatorInstance* instance, uint32_t radix, char* buffer, int buffer_size) {
    if (!instance || !instance->manager) return -1;

    std::wstring result = instance->manager->GetResultForRadix(radix, 64, true);
    std::string utf8 = wstring_to_utf8(result);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

int calculator_get_result_hex(CalculatorInstance* instance, char* buffer, int buffer_size) {
    return get_result_for_radix(instance, 16, buffer, buffer_size);
}

int calculator_get_result_dec(CalculatorInstance* instance, char* buffer, int buffer_size) {
    return get_result_for_radix(instance, 10, buffer, buffer_size);
}

int calculator_get_result_oct(CalculatorInstance* instance, char* buffer, int buffer_size) {
    return get_result_for_radix(instance, 8, buffer, buffer_size);
}

int calculator_get_result_bin(CalculatorInstance* instance, char* buffer, int buffer_size) {
    return get_result_for_radix(instance, 2, buffer, buffer_size);
}

int calculator_get_binary_display(CalculatorInstance* instance, char* buffer, int buffer_size) {
    if (!instance || !instance->manager || buffer_size < 65) return -1;

    std::wstring binResult = instance->manager->GetResultForRadix(2, 64, false);

    // Pad to 64 characters
    std::string result(64, '0');
    std::string binUtf8 = wstring_to_utf8(binResult);

    // Remove any spaces or other formatting
    std::string cleanBin;
    for (char c : binUtf8) {
        if (c == '0' || c == '1') {
            cleanBin += c;
        }
    }

    // Copy from the end (least significant bits)
    int srcLen = static_cast<int>(cleanBin.length());
    int startPos = 64 - srcLen;
    if (startPos < 0) startPos = 0;

    for (int i = startPos, j = 0; i < 64 && j < srcLen; i++, j++) {
        result[i] = cleanBin[j];
    }

    return copy_to_buffer(result, buffer, buffer_size);
}

// ============================================================================
// Word Size Functions (for Programmer Mode)
// ============================================================================

void calculator_set_word_width(CalculatorInstance* instance, CalcWordType word_type) {
    if (!instance || !instance->manager) return;

    CalculationManager::Command cmd;
    switch (word_type) {
        case CALC_WORD_QWORD: cmd = CalculationManager::Command::CommandQword; break;
        case CALC_WORD_DWORD: cmd = CalculationManager::Command::CommandDword; break;
        case CALC_WORD_WORD:  cmd = CalculationManager::Command::CommandWord; break;
        case CALC_WORD_BYTE:  cmd = CalculationManager::Command::CommandByte; break;
        default:              cmd = CalculationManager::Command::CommandQword; break;
    }

    instance->manager->SendCommand(cmd);
    instance->currentWordType = word_type;
}

int calculator_get_word_width(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        auto numwidth = instance->manager->GetCurrentNumWidth();
        switch (numwidth) {
            case NUM_WIDTH::QWORD_WIDTH: return CALC_WORD_QWORD;
            case NUM_WIDTH::DWORD_WIDTH: return CALC_WORD_DWORD;
            case NUM_WIDTH::WORD_WIDTH:  return CALC_WORD_WORD;
            case NUM_WIDTH::BYTE_WIDTH:  return CALC_WORD_BYTE;
            default:                     return CALC_WORD_QWORD;
        }
    }
    return CALC_WORD_QWORD;
}

// ============================================================================
// Carry Flag Functions (for Rotate Through Carry)
// ============================================================================

void calculator_set_carry_flag(CalculatorInstance* instance, int carry) {
    if (instance) {
        instance->carryFlag = carry ? 1 : 0;
        if (instance->manager) {
            instance->manager->SetCarryBit(instance->carryFlag);
        }
    }
}

int calculator_get_carry_flag(CalculatorInstance* instance) {
    if (instance) {
        if (instance->manager) {
            instance->carryFlag = instance->manager->GetCarryBit();
        }
        return static_cast<int>(instance->carryFlag);
    }
    return 0;
}

// ============================================================================
// Scientific Mode Functions Implementation
// ============================================================================

void calculator_set_angle_type(CalculatorInstance* instance, CalcAngleType angle_type) {
    if (!instance || !instance->manager) return;

    CalculationManager::Command cmd;
    switch (angle_type) {
        case CALC_ANGLE_DEGREES:  cmd = CalculationManager::Command::CommandDEG; break;
        case CALC_ANGLE_RADIANS:  cmd = CalculationManager::Command::CommandRAD; break;
        case CALC_ANGLE_GRADIANS: cmd = CalculationManager::Command::CommandGRAD; break;
        default:                  cmd = CalculationManager::Command::CommandDEG; break;
    }

    instance->manager->SendCommand(cmd);
    instance->currentAngleType = angle_type;
}

int calculator_get_angle_type(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        auto mode = instance->manager->GetCurrentDegreeMode();
        switch (mode) {
            case CalculationManager::Command::CommandDEG:  return CALC_ANGLE_DEGREES;
            case CalculationManager::Command::CommandRAD:  return CALC_ANGLE_RADIANS;
            case CalculationManager::Command::CommandGRAD: return CALC_ANGLE_GRADIANS;
            default:                                       return CALC_ANGLE_DEGREES;
        }
    }
    return CALC_ANGLE_DEGREES;
}

// ============================================================================
// Memory Functions Implementation
// ============================================================================

void calculator_memory_store(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        instance->manager->MemorizeNumber();
    }
}

void calculator_memory_recall(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        instance->manager->MemorizedNumberLoad(0);
    }
}

void calculator_memory_add(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        instance->manager->MemorizedNumberAdd(0);
    }
}

void calculator_memory_subtract(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        instance->manager->MemorizedNumberSubtract(0);
    }
}

void calculator_memory_clear(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        instance->manager->MemorizedNumberClearAll();
    }
}

int calculator_memory_get_count(CalculatorInstance* instance) {
    if (instance && instance->display) {
        return static_cast<int>(instance->display->memorizedNumbers.size());
    }
    return 0;
}

int calculator_memory_get_at(CalculatorInstance* instance, int index, char* buffer, int buffer_size) {
    if (!instance || !instance->display) return -1;

    if (index < 0 || index >= static_cast<int>(instance->display->memorizedNumbers.size())) {
        return -1;
    }

    std::string utf8 = wstring_to_utf8(instance->display->memorizedNumbers[index]);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

void calculator_memory_load_at(CalculatorInstance* instance, int index) {
    if (instance && instance->manager && index >= 0) {
        instance->manager->MemorizedNumberLoad(static_cast<unsigned int>(index));
    }
}

void calculator_memory_add_at(CalculatorInstance* instance, int index) {
    if (instance && instance->manager && index >= 0) {
        instance->manager->MemorizedNumberAdd(static_cast<unsigned int>(index));
    }
}

void calculator_memory_subtract_at(CalculatorInstance* instance, int index) {
    if (instance && instance->manager && index >= 0) {
        instance->manager->MemorizedNumberSubtract(static_cast<unsigned int>(index));
    }
}

void calculator_memory_clear_at(CalculatorInstance* instance, int index) {
    if (instance && instance->manager && index >= 0) {
        unsigned int uIndex = static_cast<unsigned int>(index);

        instance->manager->MemorizedNumberClear(uIndex);

        if (uIndex < instance->display->memorizedNumbers.size()) {
            instance->display->memorizedNumbers.erase(
                instance->display->memorizedNumbers.begin() + index
            );

            instance->manager->SetMemorizedNumbersString();
        }
    }
}

void calculator_memory_clear_all(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        instance->manager->MemorizedNumberClearAll();
    }
}

// ============================================================================
// History Functions Implementation
// ============================================================================

int calculator_history_get_count(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        return static_cast<int>(instance->manager->GetHistoryItems().size());
    }
    return 0;
}

int calculator_history_get_max_size(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        return static_cast<int>(instance->manager->MaxHistorySize());
    }
    return 0;
}

int calculator_history_get_expression_at(CalculatorInstance* instance, int index, char* buffer, int buffer_size) {
    if (!instance || !instance->manager) return -1;

    const auto& history = instance->manager->GetHistoryItems();
    if (index < 0 || index >= static_cast<int>(history.size())) {
        return -1;
    }

    std::string utf8 = wstring_to_utf8(history[index]->historyItemVector.expression);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

int calculator_history_get_result_at(CalculatorInstance* instance, int index, char* buffer, int buffer_size) {
    if (!instance || !instance->manager) return -1;

    const auto& history = instance->manager->GetHistoryItems();
    if (index < 0 || index >= static_cast<int>(history.size())) {
        return -1;
    }

    std::string utf8 = wstring_to_utf8(history[index]->historyItemVector.result);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

int calculator_is_in_history_load_mode(CalculatorInstance* instance) {
    if (instance) {
        return instance->isInHistoryLoadMode ? 1 : 0;
    }
    return 0;
}

void calculator_set_history_load_mode(CalculatorInstance* instance, int enabled) {
    if (instance) {
        instance->isInHistoryLoadMode = (enabled != 0);
        if (instance->manager) {
            instance->manager->SetInHistoryItemLoadMode(instance->isInHistoryLoadMode);
        }
    }
}

void calculator_history_load_at(CalculatorInstance* instance, int index) {
    if (!instance || !instance->manager) return;

    const auto& history = instance->manager->GetHistoryItems();
    if (index < 0 || index >= static_cast<int>(history.size())) return;

    auto& historyItem = history[index];
    auto& commands = historyItem->historyItemVector.spCommands;

    if (!commands || commands->empty()) return;

    // Suppress intermediate display updates during history command replay
    instance->manager->SetInHistoryItemLoadMode(true);

    // Clear current entry state in the current mode without resetting mode/memory
    instance->manager->SendCommand(CalculationManager::Command::CommandCLEAR);

    // Resend all commands from the history item (matching StandardCalculatorViewModel.cs)
    for (auto& command : *commands) {
        auto commandType = command->GetCommandType();

        switch (commandType) {
            case CalculationManager::CommandType::UnaryCommand: {
                auto unaryCmd = static_cast<IUnaryCommand*>(command.get());
                const auto& cmdList = unaryCmd->GetCommands();
                if (cmdList && !cmdList->empty()) {
                    for (int cmd : *cmdList) {
                        if (is_valid_replay_command(cmd)) {
                            instance->manager->SendCommand(static_cast<CalculationManager::Command>(cmd));
                        }
                    }
                }
                break;
            }
            case CalculationManager::CommandType::BinaryCommand: {
                auto binaryCmd = static_cast<IBinaryCommand*>(command.get());
                int cmd = binaryCmd->GetCommand();
                if (is_valid_replay_command(cmd)) {
                    instance->manager->SendCommand(static_cast<CalculationManager::Command>(cmd));
                }
                break;
            }
            case CalculationManager::CommandType::OperandCommand: {
                auto opndCmd = static_cast<IOpndCommand*>(command.get());
                const auto& cmdList = opndCmd->GetCommands();
                if (cmdList && !cmdList->empty()) {
                    bool needSign = opndCmd->IsNegative();
                    for (int cmd : *cmdList) {
                        if (is_valid_replay_command(cmd)) {
                            instance->manager->SendCommand(static_cast<CalculationManager::Command>(cmd));
                            if (needSign && cmd != CMD_0 && cmd != CMD_DECIMAL) {
                                instance->manager->SendCommand(CalculationManager::Command::CommandSIGN);
                                needSign = false;
                            }
                        }
                    }
                    if (needSign) {
                        instance->manager->SendCommand(CalculationManager::Command::CommandSIGN);
                    }
                }
                break;
            }
            case CalculationManager::CommandType::Parentheses: {
                auto parenCmd = static_cast<IParenthesisCommand*>(command.get());
                int cmd = parenCmd->GetCommand();
                if (is_valid_replay_command(cmd)) {
                    instance->manager->SendCommand(static_cast<CalculationManager::Command>(cmd));
                }
                break;
            }
            default:
                break;
        }
    }

    // Re-enable display updates before finalizing with equals
    instance->manager->SetInHistoryItemLoadMode(false);

    // Send equals to update display and create history entry
    instance->manager->SendCommand(static_cast<CalculationManager::Command>(IDC_EQU));

    // Immediately remove the history entry that was just created
    // This matches Microsoft Calculator's behavior where clicking history
    // doesn't create a new entry until the user continues with an operator
    const auto& newHistory = instance->manager->GetHistoryItems();
    if (!newHistory.empty()) {
        instance->manager->RemoveHistoryItem(static_cast<unsigned int>(newHistory.size() - 1));
    }

    // Set flag to track that we're in "history load" state
    instance->isInHistoryLoadMode = true;
}

int calculator_history_remove_at(CalculatorInstance* instance, int index) {
    if (instance && instance->manager && index >= 0) {
        return instance->manager->RemoveHistoryItem(static_cast<unsigned int>(index)) ? 1 : 0;
    }
    return 0;
}

void calculator_history_clear(CalculatorInstance* instance) {
    if (instance && instance->manager) {
        instance->manager->ClearHistory();
    }
}

// ============================================================================
// Per-Mode History Functions (NEW)
// ============================================================================

int calculator_history_get_count_for_mode(CalculatorInstance* instance, CalcMode mode) {
    if (instance && instance->manager) {
        CalculationManager::CalculatorMode calcMode;
        switch (mode) {
            case CALC_MODE_STANDARD:
                calcMode = CalculationManager::CalculatorMode::Standard;
                break;
            case CALC_MODE_SCIENTIFIC:
                calcMode = CalculationManager::CalculatorMode::Scientific;
                break;
            case CALC_MODE_PROGRAMMER:
                // Programmer mode uses Standard mode history
                calcMode = CalculationManager::CalculatorMode::Standard;
                break;
            default:
                return 0;
        }
        return static_cast<int>(instance->manager->GetHistoryItems(calcMode).size());
    }
    return 0;
}

int calculator_history_get_expression_at_for_mode(CalculatorInstance* instance, CalcMode mode, int index, char* buffer, int buffer_size) {
    if (!instance || !instance->manager) return -1;

    CalculationManager::CalculatorMode calcMode;
    switch (mode) {
        case CALC_MODE_STANDARD:
            calcMode = CalculationManager::CalculatorMode::Standard;
            break;
        case CALC_MODE_SCIENTIFIC:
            calcMode = CalculationManager::CalculatorMode::Scientific;
            break;
        case CALC_MODE_PROGRAMMER:
            // Programmer mode uses Standard mode history
            calcMode = CalculationManager::CalculatorMode::Standard;
            break;
        default:
            return -1;
    }

    const auto& history = instance->manager->GetHistoryItems(calcMode);
    if (index < 0 || index >= static_cast<int>(history.size())) {
        return -1;
    }

    std::string utf8 = wstring_to_utf8(history[index]->historyItemVector.expression);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

int calculator_history_get_result_at_for_mode(CalculatorInstance* instance, CalcMode mode, int index, char* buffer, int buffer_size) {
    if (!instance || !instance->manager) return -1;

    CalculationManager::CalculatorMode calcMode;
    switch (mode) {
        case CALC_MODE_STANDARD:
            calcMode = CalculationManager::CalculatorMode::Standard;
            break;
        case CALC_MODE_SCIENTIFIC:
            calcMode = CalculationManager::CalculatorMode::Scientific;
            break;
        case CALC_MODE_PROGRAMMER:
            // Programmer mode uses Standard mode history
            calcMode = CalculationManager::CalculatorMode::Standard;
            break;
        default:
            return -1;
    }

    const auto& history = instance->manager->GetHistoryItems(calcMode);
    if (index < 0 || index >= static_cast<int>(history.size())) {
        return -1;
    }

    std::string utf8 = wstring_to_utf8(history[index]->historyItemVector.result);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

int calculator_history_get_json_for_mode(CalculatorInstance* instance, CalcMode mode, char* buffer, int buffer_size) {
    if (!instance || !instance->manager) return -1;

    CalculationManager::CalculatorMode calcMode;
    switch (mode) {
        case CALC_MODE_STANDARD:
            calcMode = CalculationManager::CalculatorMode::Standard;
            break;
        case CALC_MODE_SCIENTIFIC:
            calcMode = CalculationManager::CalculatorMode::Scientific;
            break;
        case CALC_MODE_PROGRAMMER:
            calcMode = CalculationManager::CalculatorMode::Standard;
            break;
        default:
            return -1;
    }

    const auto& history = instance->manager->GetHistoryItems(calcMode);
    std::string json = "[";
    for (size_t i = 0; i < history.size(); ++i) {
        if (i > 0) json += ",";
        const auto& vec = history[i]->historyItemVector;
        json += "{\"expression\":\"" + json_escape(wstring_to_utf8(vec.expression)) + "\"";
        json += ",\"result\":\"" + json_escape(wstring_to_utf8(vec.result)) + "\"";
        json += ",\"tokens\":[";
        if (vec.spTokens) {
            for (size_t t = 0; t < vec.spTokens->size(); ++t) {
                if (t > 0) json += ",";
                const auto& tok = (*vec.spTokens)[t];
                json += "[\"" + json_escape(wstring_to_utf8(tok.first)) + "\"," + std::to_string(tok.second) + "]";
            }
        }
        json += "],\"commands\":";
        if (vec.spCommands) {
            json += serialize_commands_to_json(*vec.spCommands);
        } else {
            json += "[]";
        }
        json += "}";
    }
    json += "]";
    return copy_to_buffer(json, buffer, buffer_size);
}

void calculator_history_set_from_vector(CalculatorInstance* instance, const char* json_data) {
    if (!instance || !instance->manager || !json_data) return;

    JsonReader reader{json_data, std::strlen(json_data), 0};
    if (!reader.consume('[')) return;

    std::vector<std::shared_ptr<CalculationManager::HISTORYITEM>> items;
    if (!reader.consume(']')) {
        do {
            std::shared_ptr<CalculationManager::HISTORYITEM> item;
            if (!reader.parseHistoryItem(item)) return;
            items.push_back(std::move(item));
        } while (reader.consume(','));
        if (!reader.consume(']')) return;
    }

    instance->manager->ClearHistory();
    instance->manager->SetHistoryItems(items);
}

void calculator_history_clear_for_mode(CalculatorInstance* instance, CalcMode mode) {
    if (!instance || !instance->manager) return;

    CalculationManager::CalculatorMode calcMode;
    switch (mode) {
        case CALC_MODE_STANDARD:
            calcMode = CalculationManager::CalculatorMode::Standard;
            break;
        case CALC_MODE_SCIENTIFIC:
            calcMode = CalculationManager::CalculatorMode::Scientific;
            break;
        case CALC_MODE_PROGRAMMER:
            // Programmer mode does not maintain separate history; do not clobber active mode state
            return;
        default:
            return;
    }

    instance->manager->ClearHistory(calcMode);
}

// ============================================================================
// Parenthesis
// ============================================================================

int calculator_get_parenthesis_count(CalculatorInstance* instance) {
    if (instance && instance->display) {
        return static_cast<int>(instance->display->parenthesisCount);
    }
    return 0;
}

// ============================================================================
// Unit Converter Data Loader Implementation
// ============================================================================

class UnitConverterDataLoader : public UnitConversionManager::IConverterDataLoader {
public:
    void LoadData() override {
        if (m_loaded) return;

        // Define categories — names are ARB keys for localization
        // supportsNegative matches Windows Calculator (Temperature, Power, Angle)
        m_categories = {
            {0, L"categoryNameLength", false},
            {1, L"categoryNameWeight", false},
            {2, L"categoryNameTemperature", true},
            {3, L"categoryNameEnergy", false},
            {4, L"categoryNameArea", false},
            {5, L"categoryNameSpeed", false},
            {6, L"categoryNameTime", false},
            {7, L"categoryNamePower", true},
            {8, L"categoryNameData", false},
            {9, L"categoryNamePressure", false},
            {10, L"categoryNameAngle", true},
            {11, L"categoryNameVolume", false},
        };

        // Define units for each category
        initLengthUnits();
        initWeightUnits();
        initTemperatureUnits();
        initEnergyUnits();
        initAreaUnits();
        initSpeedUnits();
        initTimeUnits();
        initPowerUnits();
        initDataUnits();
        initPressureUnits();
        initAngleUnits();
        initVolumeUnits();

        m_loaded = true;
    }

    static constexpr int kCurrencyCategoryId = 12;

    void setCurrencyEnabled(bool enabled) {
        m_currencyEnabled = enabled;
        bool hasCurrency = false;
        for (auto it = m_categories.begin(); it != m_categories.end(); ++it) {
            if (it->id == kCurrencyCategoryId) {
                hasCurrency = true;
                if (!enabled) {
                    m_categories.erase(it);
                }
                break;
            }
        }
        if (enabled && !hasCurrency) {
            m_categories.push_back({kCurrencyCategoryId, L"categoryNameCurrency", false});
        }
    }

    std::vector<UnitConversionManager::Category> GetOrderedCategories() override {
        return m_categories;
    }

    std::vector<UnitConversionManager::Unit> GetOrderedUnits(const UnitConversionManager::Category& c) override {
        auto it = m_categoryUnits.find(c.id);
        if (it != m_categoryUnits.end()) {
            return it->second;
        }
        return {};
    }

    std::unordered_map<UnitConversionManager::Unit, UnitConversionManager::ConversionData, UnitConversionManager::UnitHash>
    LoadOrderedRatios(const UnitConversionManager::Unit& u) override {
        auto it = m_ratios.find(u.id);
        if (it != m_ratios.end()) {
            return it->second;
        }
        return {};
    }

    bool SupportsCategory(const UnitConversionManager::Category& target) override {
        for (const auto& cat : m_categories) {
            if (cat.id == target.id) return true;
        }
        return false;
    }

private:
    bool m_loaded = false;
    bool m_currencyEnabled = false;
    std::vector<UnitConversionManager::Category> m_categories;
    std::unordered_map<int, std::vector<UnitConversionManager::Unit>> m_categoryUnits;
    std::unordered_map<int, std::unordered_map<UnitConversionManager::Unit, UnitConversionManager::ConversionData, UnitConversionManager::UnitHash>> m_ratios;
    std::unordered_map<int, UnitConversionManager::Unit> m_unitById; // Map unit ID to complete Unit object
    std::unordered_map<int, int> m_unitOrder; // Map unit ID to order (weight)
    std::unordered_map<int, std::wstring> m_unitAccessibleName; // Map unit ID to accessible name
    std::unordered_map<int, bool> m_unitIsConversionSource; // Map unit ID to isConversionSource
    std::unordered_map<int, bool> m_unitIsConversionTarget; // Map unit ID to isConversionTarget

    void addUnit(int categoryId, int unitId, const std::wstring& name, const std::wstring& abbr, int order = 0, bool isWhimsical = false, bool isConversionSource = false, bool isConversionTarget = false) {
        UnitConversionManager::Unit unit(unitId, name, abbr, isConversionSource, isConversionTarget, isWhimsical);
        m_categoryUnits[categoryId].push_back(unit);
        m_unitById[unitId] = unit; // Store complete unit object
        m_unitOrder[unitId] = order; // Store unit order (weight)
        m_unitAccessibleName[unitId] = name; // Store accessible name (same as name for now)
        m_unitIsConversionSource[unitId] = isConversionSource; // Store isConversionSource
        m_unitIsConversionTarget[unitId] = isConversionTarget; // Store isConversionTarget
    }

    void addRatio(int fromUnitId, int toUnitId, double ratio, double offset = 0.0, bool offsetFirst = false) {
        // Use complete Unit objects from m_unitById instead of creating empty ones
        // The structure is: m_ratios[fromUnitId][toUnit] = conversionData
        m_ratios[fromUnitId][m_unitById[toUnitId]] = UnitConversionManager::ConversionData(ratio, offset, offsetFirst);
    }

    // Helper function to automatically add bidirectional conversions between all units in a category
    // based on conversion factors to a base unit (like the original Windows Calculator implementation)
    void addBidirectionalConversions(int categoryId, std::vector<std::pair<int, double>> unitFactors) {
        // unitFactors: vector of (unitId, factorToBaseUnit)
        // For each pair of units, calculate the conversion ratio: factor_A / factor_B
        for (size_t i = 0; i < unitFactors.size(); i++) {
            for (size_t j = 0; j < unitFactors.size(); j++) {
                int fromUnitId = unitFactors[i].first;
                int toUnitId = unitFactors[j].first;
                double fromFactor = unitFactors[i].second;
                double toFactor = unitFactors[j].second;

                if (i == j) {
                    // Same unit: add identity conversion (ratio = 1.0)
                    addRatio(fromUnitId, toUnitId, 1.0);
                } else {
                    // Different units: calculate conversion ratio
                    double ratio = fromFactor / toFactor;
                    addRatio(fromUnitId, toUnitId, ratio);
                }
            }
        }
    }

    void initLengthUnits() {
        // Length units (category 0) - names are ARB keys for localization
        addUnit(0, 100, L"unitNameMeter", L"unitAbbreviationMeter", 0, false, true, false);
        addUnit(0, 101, L"unitNameKilometer", L"unitAbbreviationKilometer");
        addUnit(0, 102, L"unitNameCentimeter", L"unitAbbreviationCentimeter", 0, false, false, true);
        addUnit(0, 103, L"unitNameMillimeter", L"unitAbbreviationMillimeter");
        addUnit(0, 104, L"unitNameMicron", L"unitAbbreviationMicron");
        addUnit(0, 105, L"unitNameNanometer", L"unitAbbreviationNanometer");
        addUnit(0, 106, L"unitNameMile", L"unitAbbreviationMile");
        addUnit(0, 107, L"unitNameYard", L"unitAbbreviationYard");
        addUnit(0, 108, L"unitNameFoot", L"unitAbbreviationFoot");
        addUnit(0, 109, L"unitNameInch", L"unitAbbreviationInch");
        addUnit(0, 110, L"unitNameNauticalMile", L"unitAbbreviationNauticalMile");
        addUnit(0, 111, L"unitNameAngstrom", L"unitAbbreviationAngstrom");

        // Whimsical units (at the end)
        addUnit(0, 180, L"unitNamePaperclip", L"unitAbbreviationPaperclip", 0, true);
        addUnit(0, 181, L"unitNameHand", L"unitAbbreviationHand", 0, true);
        addUnit(0, 182, L"unitNameJumboJet", L"unitAbbreviationJumboJet", 0, true);

        // Use automatic bidirectional conversion based on factors to meters (base unit)
        // Factors are relative to meters: 1 m = 1.0, 1 km = 1000 m, etc.
        std::vector<std::pair<int, double>> lengthFactors;
        lengthFactors.push_back(std::make_pair(100, 1.0));          // Meters (base)
        lengthFactors.push_back(std::make_pair(101, 1000.0));       // Kilometers
        lengthFactors.push_back(std::make_pair(102, 0.01));         // Centimeters
        lengthFactors.push_back(std::make_pair(103, 0.001));        // Millimeters
        lengthFactors.push_back(std::make_pair(104, 0.000001));     // Micrometers
        lengthFactors.push_back(std::make_pair(105, 0.000000001));  // Nanometers
        lengthFactors.push_back(std::make_pair(106, 1609.344));     // Miles
        lengthFactors.push_back(std::make_pair(107, 0.9144));       // Yards
        lengthFactors.push_back(std::make_pair(108, 0.3048));       // Feet
        lengthFactors.push_back(std::make_pair(109, 0.0254));       // Inches
        lengthFactors.push_back(std::make_pair(110, 1852.0));       // Nautical miles
        lengthFactors.push_back(std::make_pair(111, 0.0000000001)); // Angstroms
        lengthFactors.push_back(std::make_pair(180, 0.035052));     // Paperclips
        lengthFactors.push_back(std::make_pair(181, 0.18669));      // Hands
        lengthFactors.push_back(std::make_pair(182, 76.0));         // Jumbo jets
        addBidirectionalConversions(0, lengthFactors);
    }

    void initWeightUnits() {
        // Weight units (category 1) - names are ARB keys for localization
        addUnit(1, 207, L"unitNameCarat", L"unitAbbreviationCarat");
        addUnit(1, 202, L"unitNameMilligram", L"unitAbbreviationMilligram");
        addUnit(1, 208, L"unitNameCentigram", L"unitAbbreviationCentigram");
        addUnit(1, 209, L"unitNameDecigram", L"unitAbbreviationDecigram");
        addUnit(1, 201, L"unitNameGram", L"unitAbbreviationGram");
        addUnit(1, 210, L"unitNameDecagram", L"unitAbbreviationDecagram");
        addUnit(1, 211, L"unitNameHectogram", L"unitAbbreviationHectogram");
        addUnit(1, 200, L"unitNameKilogram", L"unitAbbreviationKilogram", 0, false, true, false);
        addUnit(1, 203, L"unitNameTonne", L"unitAbbreviationTonne");
        addUnit(1, 205, L"unitNameOunce", L"unitAbbreviationOunce");
        addUnit(1, 204, L"unitNamePound", L"unitAbbreviationPound", 0, false, false, true);
        addUnit(1, 206, L"unitNameStone", L"unitAbbreviationStone");
        addUnit(1, 212, L"unitNameShortTon", L"unitAbbreviationShortTon");
        addUnit(1, 213, L"unitNameLongTon", L"unitAbbreviationLongTon");

        // Whimsical units (at the end)
        addUnit(1, 280, L"unitNameSnowflake", L"unitAbbreviationSnowflake", 0, true);
        addUnit(1, 281, L"unitNameSoccerBall", L"unitAbbreviationSoccerBall", 0, true);
        addUnit(1, 282, L"unitNameElephant", L"unitAbbreviationElephant", 0, true);
        addUnit(1, 283, L"unitNameWhale", L"unitAbbreviationWhale", 0, true);

        // Use automatic bidirectional conversion based on factors to kilograms (base unit)
        std::vector<std::pair<int, double>> weightFactors;
        weightFactors.push_back(std::make_pair(207, 0.0002));        // Carats
        weightFactors.push_back(std::make_pair(202, 0.000001));     // Milligrams
        weightFactors.push_back(std::make_pair(208, 0.00001));      // Centigrams
        weightFactors.push_back(std::make_pair(209, 0.0001));       // Decigrams
        weightFactors.push_back(std::make_pair(201, 0.001));        // Grams
        weightFactors.push_back(std::make_pair(210, 0.01));         // Decagrams
        weightFactors.push_back(std::make_pair(211, 0.1));          // Hectograms
        weightFactors.push_back(std::make_pair(200, 1.0));          // Kilograms (base)
        weightFactors.push_back(std::make_pair(203, 1000.0));       // Metric tons
        weightFactors.push_back(std::make_pair(205, 0.028349523125)); // Ounces
        weightFactors.push_back(std::make_pair(204, 0.45359237));   // Pounds
        weightFactors.push_back(std::make_pair(206, 6.35029318));   // Stones
        weightFactors.push_back(std::make_pair(212, 907.18474));    // Short tons
        weightFactors.push_back(std::make_pair(213, 1016.0469088)); // Long tons (UK)
        weightFactors.push_back(std::make_pair(280, 0.000002));     // Snowflakes
        weightFactors.push_back(std::make_pair(281, 0.4325));       // Soccer balls
        weightFactors.push_back(std::make_pair(282, 4000.0));       // Elephants
        weightFactors.push_back(std::make_pair(283, 90000.0));      // Whales
        addBidirectionalConversions(1, weightFactors);
    }

    void initTemperatureUnits() {
        // Temperature units (category 2) - names are ARB keys for localization
        addUnit(2, 300, L"unitNameDegreesCelsius", L"unitAbbreviationDegreesCelsius", 0, false, true, false);
        addUnit(2, 301, L"unitNameDegreesFahrenheit", L"unitAbbreviationDegreesFahrenheit", 0, false, false, true);
        addUnit(2, 302, L"unitNameKelvin", L"unitAbbreviationKelvin");

        // Temperature conversions are special (offset-based)
        addRatio(300, 300, 1.0, 0.0, false);  // C to C: C = C * 1.0 + 0.0
        addRatio(300, 301, 1.8, 32.0, false);    // C to F: F = C * 1.8 + 32
        addRatio(300, 302, 1.0, 273.15, false);  // C to K: K = C + 273.15
        addRatio(301, 300, 0.55555555555555555555555555555556, -32.0, true); // F to C: C = (F - 32) / 1.8
        addRatio(301, 301, 1.0, 0.0, false);  // F to F: F = F * 1.0 + 0.0
        addRatio(301, 302, 0.55555555555555555555555555555556, 459.67, true); // F to K: K = (F + 459.67) / 1.8
        addRatio(302, 300, 1.0, -273.15, false); // K to C: C = K - 273.15
        addRatio(302, 301, 1.8, -459.67, false); // K to F: F = K * 1.8 - 459.67
        addRatio(302, 302, 1.0, 0.0, false);  // K to K: K = K * 1.0 + 0.0
    }

    void initEnergyUnits() {
        // Energy units (category 3) - names are ARB keys for localization
        addUnit(3, 406, L"unitNameElectronVolt", L"unitAbbreviationElectronVolt");
        addUnit(3, 400, L"unitNameJoule", L"unitAbbreviationJoule", 0, false, true, false);
        addUnit(3, 401, L"unitNameKilojoule", L"unitAbbreviationKilojoule");
        addUnit(3, 402, L"unitNameCalorie", L"unitAbbreviationCalorie");
        addUnit(3, 403, L"unitNameKilocalorie", L"unitAbbreviationKilocalorie", 0, false, false, true);
        addUnit(3, 408, L"unitNameFootPound", L"unitAbbreviationFootPound");
        addUnit(3, 407, L"unitNameBritishThermalUnit", L"unitAbbreviationBritishThermalUnit");
        addUnit(3, 405, L"unitNameKilowatthour", L"unitAbbreviationKilowatthour");

        // Whimsical units (at the end)
        addUnit(3, 480, L"unitNameBattery", L"unitAbbreviationBattery", 0, true);
        addUnit(3, 481, L"unitNameBanana", L"unitAbbreviationBanana", 0, true);
        addUnit(3, 482, L"unitNameSliceOfCake", L"unitAbbreviationSliceOfCake", 0, true);

        // Use automatic bidirectional conversion based on factors to Joules (base unit)
        // Factors are relative to Joules: 1 J = 1.0, etc.
        std::vector<std::pair<int, double>> energyFactors;
        energyFactors.push_back(std::make_pair(406, 0.0000000000000000001602176565)); // Electronvolts
        energyFactors.push_back(std::make_pair(400, 1.0));          // Joules (base)
        energyFactors.push_back(std::make_pair(401, 1000.0));       // Kilojoules
        energyFactors.push_back(std::make_pair(402, 4.184));        // Calories (thermochemical)
        energyFactors.push_back(std::make_pair(403, 4184.0));       // Kilocalories
        energyFactors.push_back(std::make_pair(408, 1.3558179483314)); // Foot-pounds
        energyFactors.push_back(std::make_pair(407, 1055.056));     // British thermal units
        energyFactors.push_back(std::make_pair(405, 3600000.0));    // Kilowatt-hours
        energyFactors.push_back(std::make_pair(480, 9000.0));       // Batteries (whimsical)
        energyFactors.push_back(std::make_pair(481, 439614.0));     // Bananas (whimsical)
        energyFactors.push_back(std::make_pair(482, 1046700.0));    // Slices of cake (whimsical)
        addBidirectionalConversions(3, energyFactors);
    }

    void initAreaUnits() {
        // Area units (category 4) - names are ARB keys for localization
        addUnit(4, 509, L"unitNameSquareMillimeter", L"unitAbbreviationSquareMillimeter");
        addUnit(4, 502, L"unitNameSquareCentimeter", L"unitAbbreviationSquareCentimeter");
        addUnit(4, 500, L"unitNameSquareMeter", L"unitAbbreviationSquareMeter", 0, false, true, false);
        addUnit(4, 503, L"unitNameHectare", L"unitAbbreviationHectare");
        addUnit(4, 501, L"unitNameSquareKilometer", L"unitAbbreviationSquareKilometer");
        addUnit(4, 507, L"unitNameSquareInch", L"unitAbbreviationSquareInch");
        addUnit(4, 506, L"unitNameSquareFoot", L"unitAbbreviationSquareFoot", 0, false, false, true);
        addUnit(4, 505, L"unitNameSquareYard", L"unitAbbreviationSquareYard");
        addUnit(4, 508, L"unitNameAcre", L"unitAbbreviationAcre");
        addUnit(4, 504, L"unitNameSquareMile", L"unitAbbreviationSquareMile");

        // Whimsical units (at the end)
        addUnit(4, 580, L"unitNameHand", L"unitAbbreviationHand", 0, true);
        addUnit(4, 581, L"unitNamePaper", L"unitAbbreviationPaper", 0, true);
        addUnit(4, 582, L"unitNameSoccerField", L"unitAbbreviationSoccerField", 0, true);
        addUnit(4, 583, L"unitNameCastle", L"unitAbbreviationCastle", 0, true);
        addUnit(4, 584, L"unitNamePyeong", L"unitAbbreviationPyeong", 0, true);

        // Use automatic bidirectional conversion (factors to square meters as base)
        std::vector<std::pair<int, double>> areaFactors;
        areaFactors.push_back(std::make_pair(509, 0.000001));    // Square millimeters
        areaFactors.push_back(std::make_pair(502, 0.0001));      // Square centimeters
        areaFactors.push_back(std::make_pair(500, 1.0));         // Square meters (base)
        areaFactors.push_back(std::make_pair(503, 10000.0));     // Hectares
        areaFactors.push_back(std::make_pair(501, 1000000.0));   // Square kilometers
        areaFactors.push_back(std::make_pair(507, 0.00064516));   // Square inches
        areaFactors.push_back(std::make_pair(506, 0.09290304));   // Square feet
        areaFactors.push_back(std::make_pair(505, 0.83612736));   // Square yards
        areaFactors.push_back(std::make_pair(508, 4046.8564224)); // Acres
        areaFactors.push_back(std::make_pair(504, 2589988.110336)); // Square miles
        areaFactors.push_back(std::make_pair(580, 0.012516104));  // Hands
        areaFactors.push_back(std::make_pair(581, 0.06032246));   // Papers
        areaFactors.push_back(std::make_pair(582, 10869.66));     // Soccer fields
        areaFactors.push_back(std::make_pair(583, 100000.0));     // Castles
        areaFactors.push_back(std::make_pair(584, 400.0 / 121.0)); // Pyeong (~3.30579)
        addBidirectionalConversions(4, areaFactors);
    }

    void initSpeedUnits() {
        // Speed units (category 5) - names are ARB keys for localization
        addUnit(5, 606, L"unitNameCentimetersPerSecond", L"unitAbbreviationCentimetersPerSecond");
        addUnit(5, 600, L"unitNameMetersPerSecond", L"unitAbbreviationMetersPerSecond");
        addUnit(5, 601, L"unitNameKilometersPerHour", L"unitAbbreviationKilometersPerHour", 0, false, true, false);
        addUnit(5, 603, L"unitNameFeetPerSecond", L"unitAbbreviationFeetPerSecond");
        addUnit(5, 602, L"unitNameMilesPerHour", L"unitAbbreviationMilesPerHour", 0, false, false, true);
        addUnit(5, 604, L"unitNameKnot", L"unitAbbreviationKnot");
        addUnit(5, 605, L"unitNameMach", L"unitAbbreviationMach");

        // Whimsical units (at the end)
        addUnit(5, 680, L"unitNameTurtle", L"unitAbbreviationTurtle", 0, true);
        addUnit(5, 681, L"unitNameHorse", L"unitAbbreviationHorse", 0, true);
        addUnit(5, 682, L"unitNameJet", L"unitAbbreviationJet", 0, true);

        // Use automatic bidirectional conversion (factors to m/s as base)
        // Factors are from original Windows Calculator code (m/s = 100 as base)
        std::vector<std::pair<int, double>> speedFactors;
        speedFactors.push_back(std::make_pair(606, 1.0));        // cm/s
        speedFactors.push_back(std::make_pair(600, 100.0));      // m/s (base)
        speedFactors.push_back(std::make_pair(601, 27.77777777777778)); // km/h
        speedFactors.push_back(std::make_pair(603, 30.48));      // ft/s
        speedFactors.push_back(std::make_pair(602, 44.704));     // mph
        speedFactors.push_back(std::make_pair(604, 51.444));     // knots
        speedFactors.push_back(std::make_pair(605, 34030.0));     // Mach
        speedFactors.push_back(std::make_pair(680, 8.94));       // Turtles (whimsical)
        speedFactors.push_back(std::make_pair(681, 2011.5));     // Horses (whimsical)
        speedFactors.push_back(std::make_pair(682, 24585.0));    // Jets (whimsical)
        addBidirectionalConversions(5, speedFactors);
    }

    void initTimeUnits() {
        // Time units (category 6) - names are ARB keys for localization
        addUnit(6, 702, L"unitNameMicrosecond", L"unitAbbreviationMicrosecond");
        addUnit(6, 701, L"unitNameMillisecond", L"unitAbbreviationMillisecond");
        addUnit(6, 700, L"unitNameSecond", L"unitAbbreviationSecond");
        addUnit(6, 704, L"unitNameMinute", L"unitAbbreviationMinute", 0, false, false, true);
        addUnit(6, 705, L"unitNameHour", L"unitAbbreviationHour", 0, false, true, false);
        addUnit(6, 706, L"unitNameDay", L"unitAbbreviationDay");
        addUnit(6, 707, L"unitNameWeek", L"unitAbbreviationWeek");
        addUnit(6, 708, L"unitNameYear", L"unitAbbreviationYear");

        // Use automatic bidirectional conversion (factors to seconds as base)
        std::vector<std::pair<int, double>> timeFactors;
        timeFactors.push_back(std::make_pair(702, 0.000001));     // Microseconds
        timeFactors.push_back(std::make_pair(701, 0.001));        // Milliseconds
        timeFactors.push_back(std::make_pair(700, 1.0));           // Seconds (base)
        timeFactors.push_back(std::make_pair(704, 60.0));         // Minutes
        timeFactors.push_back(std::make_pair(705, 3600.0));       // Hours
        timeFactors.push_back(std::make_pair(706, 86400.0));      // Days
        timeFactors.push_back(std::make_pair(707, 604800.0));     // Weeks
        timeFactors.push_back(std::make_pair(708, 31557600.0));   // Years (using 365.25 days)
        addBidirectionalConversions(6, timeFactors);
    }

    void initPowerUnits() {
        // Power units (category 7) - names are ARB keys for localization
        addUnit(7, 800, L"unitNameWatt", L"unitAbbreviationWatt");
        addUnit(7, 801, L"unitNameKilowatt", L"unitAbbreviationKilowatt", 0, false, true, false);
        addUnit(7, 803, L"unitNameHorsepower", L"unitAbbreviationHorsepower", 0, false, false, true);
        addUnit(7, 805, L"unitNameFootPoundPerMinute", L"unitAbbreviationFootPoundPerMinute");
        addUnit(7, 804, L"unitNameBTUPerMinute", L"unitAbbreviationBTUPerMinute");

        // Whimsical units (at the end)
        addUnit(7, 780, L"unitNameLightBulb", L"unitAbbreviationLightBulb", 0, true);
        addUnit(7, 781, L"unitNameHorse", L"unitAbbreviationHorse", 0, true);
        addUnit(7, 782, L"unitNameTrainEngine", L"unitAbbreviationTrainEngine", 0, true);

        // Use automatic bidirectional conversion (factors to Watts as base)
        std::vector<std::pair<int, double>> powerFactors;
        powerFactors.push_back(std::make_pair(800, 1.0));         // Watts (base)
        powerFactors.push_back(std::make_pair(801, 1000.0));      // Kilowatts
        powerFactors.push_back(std::make_pair(803, 745.69987158227022)); // Horsepower (US)
        powerFactors.push_back(std::make_pair(805, 0.0225969658055233)); // Foot-pounds/minute
        powerFactors.push_back(std::make_pair(804, 17.58426666666667)); // BTU/min
        powerFactors.push_back(std::make_pair(780, 60.0));        // Light bulbs (whimsical)
        powerFactors.push_back(std::make_pair(781, 745.7));       // Horses (whimsical)
        powerFactors.push_back(std::make_pair(782, 2982799.486329081)); // Train engines (whimsical)
        addBidirectionalConversions(7, powerFactors);
    }

    void initDataUnits() {
        // Data units (category 8) - names are ARB keys for localization
        addUnit(8, 900, L"unitNameBit", L"unitAbbreviationBit");
        addUnit(8, 899, L"unitNameNibble", L"unitAbbreviationNibble");
        addUnit(8, 901, L"unitNameByte", L"unitAbbreviationByte");
        addUnit(8, 906, L"unitNameKilobit", L"unitAbbreviationKilobit");
        addUnit(8, 907, L"unitNameKibibits", L"unitAbbreviationKibibits");
        addUnit(8, 896, L"unitNameKilobyte", L"unitAbbreviationKilobyte");
        addUnit(8, 897, L"unitNameKibibytes", L"unitAbbreviationKibibytes");
        addUnit(8, 910, L"unitNameMegabit", L"unitAbbreviationMegabit");
        addUnit(8, 911, L"unitNameMebibits", L"unitAbbreviationMebibits");
        addUnit(8, 902, L"unitNameMegabyte", L"unitAbbreviationMegabyte", 0, false, false, true);
        addUnit(8, 908, L"unitNameMebibytes", L"unitAbbreviationMebibytes");
        addUnit(8, 912, L"unitNameGigabit", L"unitAbbreviationGigabit");
        addUnit(8, 909, L"unitNameGibibits", L"unitAbbreviationGibibits");
        addUnit(8, 903, L"unitNameGigabyte", L"unitAbbreviationGigabyte", 0, false, true, false);
        addUnit(8, 913, L"unitNameGibibytes", L"unitAbbreviationGibibytes");
        addUnit(8, 914, L"unitNameTerabit", L"unitAbbreviationTerabit");
        addUnit(8, 915, L"unitNameTebibits", L"unitAbbreviationTebibits");
        addUnit(8, 904, L"unitNameTerabyte", L"unitAbbreviationTerabyte");
        addUnit(8, 916, L"unitNameTebibytes", L"unitAbbreviationTebibytes");
        addUnit(8, 917, L"unitNamePetabit", L"unitAbbreviationPetabit");
        addUnit(8, 918, L"unitNamePebibits", L"unitAbbreviationPebibits");
        addUnit(8, 905, L"unitNamePetabyte", L"unitAbbreviationPetabyte");
        addUnit(8, 919, L"unitNamePebibytes", L"unitAbbreviationPebibytes");
        addUnit(8, 920, L"unitNameExabits", L"unitAbbreviationExabits");
        addUnit(8, 921, L"unitNameExbibits", L"unitAbbreviationExbibits");
        addUnit(8, 922, L"unitNameExabytes", L"unitAbbreviationExabytes");
        addUnit(8, 923, L"unitNameExbibytes", L"unitAbbreviationExbibytes");
        addUnit(8, 924, L"unitNameZetabits", L"unitAbbreviationZetabits");
        addUnit(8, 925, L"unitNameZebibits", L"unitAbbreviationZebibits");
        addUnit(8, 926, L"unitNameZetabytes", L"unitAbbreviationZetabytes");
        addUnit(8, 927, L"unitNameZebibytes", L"unitAbbreviationZebibytes");
        addUnit(8, 928, L"unitNameYottabit", L"unitAbbreviationYottabit");
        addUnit(8, 929, L"unitNameYobibits", L"unitAbbreviationYobibits");
        addUnit(8, 930, L"unitNameYottabyte", L"unitAbbreviationYottabyte");
        addUnit(8, 931, L"unitNameYobibytes", L"unitAbbreviationYobibytes");

        // Whimsical units (at the end)
        addUnit(8, 880, L"unitNameFloppyDisk", L"unitAbbreviationFloppyDisk", 0, true);
        addUnit(8, 881, L"unitNameCD", L"unitAbbreviationCD", 0, true);
        addUnit(8, 882, L"unitNameDVD", L"unitAbbreviationDVD", 0, true);

        // Use automatic bidirectional conversion based on factors to Megabytes (base unit for display)
        // Factors are relative to Megabytes: 1 MB = 1.0, etc.
        std::vector<std::pair<int, double>> dataFactors;
        dataFactors.push_back(std::make_pair(900, 0.000000125));  // Bits
        dataFactors.push_back(std::make_pair(899, 0.0000005));     // Nibbles
        dataFactors.push_back(std::make_pair(901, 0.000001));      // Bytes
        dataFactors.push_back(std::make_pair(906, 0.000125));      // Kilobits
        dataFactors.push_back(std::make_pair(907, 0.000128));      // Kibibits
        dataFactors.push_back(std::make_pair(896, 0.001));         // Kilobytes
        dataFactors.push_back(std::make_pair(897, 0.001024));      // Kibibytes
        dataFactors.push_back(std::make_pair(910, 0.125));         // Megabits
        dataFactors.push_back(std::make_pair(911, 0.131072));      // Mebibits
        dataFactors.push_back(std::make_pair(902, 1.0));           // Megabytes (base)
        dataFactors.push_back(std::make_pair(908, 1.048576));      // Mebibytes
        dataFactors.push_back(std::make_pair(912, 125.0));         // Gigabits
        dataFactors.push_back(std::make_pair(909, 134.217728));    // Gibibits
        dataFactors.push_back(std::make_pair(903, 1000.0));        // Gigabytes
        dataFactors.push_back(std::make_pair(913, 1073.741824));   // Gibibytes
        dataFactors.push_back(std::make_pair(914, 125000.0));      // Terabits
        dataFactors.push_back(std::make_pair(915, 137438.953472)); // Tebibits
        dataFactors.push_back(std::make_pair(904, 1000000.0));     // Terabytes
        dataFactors.push_back(std::make_pair(916, 1099511.627776)); // Tebibytes
        dataFactors.push_back(std::make_pair(917, 125000000.0));   // Petabits
        dataFactors.push_back(std::make_pair(918, 140737488.355328)); // Pebibits
        dataFactors.push_back(std::make_pair(905, 1000000000.0));  // Petabytes
        dataFactors.push_back(std::make_pair(919, 1125899906.842624)); // Pebibytes
        dataFactors.push_back(std::make_pair(920, 125000000000.0)); // Exabits
        dataFactors.push_back(std::make_pair(921, 144115188075.855872)); // Exbibits
        dataFactors.push_back(std::make_pair(922, 1000000000000.0)); // Exabytes
        dataFactors.push_back(std::make_pair(923, 1152921504606.846976)); // Exbibytes
        dataFactors.push_back(std::make_pair(924, 125000000000000.0)); // Zetabits
        dataFactors.push_back(std::make_pair(925, 147573952589676.412928)); // Zebibits
        dataFactors.push_back(std::make_pair(926, 1000000000000000.0)); // Zetabytes
        dataFactors.push_back(std::make_pair(927, 1180591620717411.303424)); // Zebibytes
        dataFactors.push_back(std::make_pair(928, 125000000000000000.0)); // Yottabits
        dataFactors.push_back(std::make_pair(929, 151115727451828646.838272)); // Yobibits
        dataFactors.push_back(std::make_pair(930, 1000000000000000000.0)); // Yottabytes
        dataFactors.push_back(std::make_pair(931, 1208925819614629174.706176)); // Yobibytes
        dataFactors.push_back(std::make_pair(880, 1.474560));      // Floppy disks (whimsical, 1.44 MB)
        dataFactors.push_back(std::make_pair(881, 700.0));         // CDs (whimsical, 700 MB)
        dataFactors.push_back(std::make_pair(882, 4700.0));        // DVDs (whimsical, 4.7 GB)
        addBidirectionalConversions(8, dataFactors);
    }

    void initPressureUnits() {
        // Pressure units (category 9) - names are ARB keys for localization
        addUnit(9, 1003, L"unitNameAtmosphere", L"unitAbbreviationAtmosphere", 0, false, true, false);
        addUnit(9, 1002, L"unitNameBar", L"unitAbbreviationBar", 0, false, false, true);
        addUnit(9, 1001, L"unitNameKiloPascal", L"unitAbbreviationKiloPascal");
        addUnit(9, 1005, L"unitNameMillimeterOfMercury", L"unitAbbreviationMillimeterOfMercury");
        addUnit(9, 1000, L"unitNamePascal", L"unitAbbreviationPascal");
        addUnit(9, 1004, L"unitNamePSI", L"unitAbbreviationPSI");

        // Use automatic bidirectional conversion based on factors to Pascals (base unit)
        // Factors are relative to Pascals: 1 Pa = 1.0
        std::vector<std::pair<int, double>> pressureFactors;
        pressureFactors.push_back(std::make_pair(1003, 101325.0));      // Atmospheres (1 atm = 101325 Pa)
        pressureFactors.push_back(std::make_pair(1002, 100000.0));      // Bars (1 bar = 100000 Pa)
        pressureFactors.push_back(std::make_pair(1001, 1000.0));        // Kilopascals (1 kPa = 1000 Pa)
        pressureFactors.push_back(std::make_pair(1005, 133.322));       // Millimeters of mercury (1 mmHg ≈ 133.322 Pa)
        pressureFactors.push_back(std::make_pair(1000, 1.0));           // Pascals (base)
        pressureFactors.push_back(std::make_pair(1004, 6894.757));      // PSI (1 psi ≈ 6894.757 Pa)
        addBidirectionalConversions(9, pressureFactors);
    }

    void initAngleUnits() {
        // Angle units (category 10) - names are ARB keys for localization
        addUnit(10, 1100, L"unitNameDegree", L"unitAbbreviationDegree", 0, false, true, false);
        addUnit(10, 1101, L"unitNameRadian", L"unitAbbreviationRadian", 0, false, false, true);
        addUnit(10, 1102, L"unitNameGradian", L"unitAbbreviationGradian");

        // Bidirectional conversions relative to Degrees (matching Windows Calculator)
        std::vector<std::pair<int, double>> angleFactors;
        angleFactors.push_back(std::make_pair(1100, 1.0));                // Degrees (base)
        angleFactors.push_back(std::make_pair(1101, 57.29577951308233));  // Radians (180 / pi)
        angleFactors.push_back(std::make_pair(1102, 0.9));                // Gradians (9 / 10)
        addBidirectionalConversions(10, angleFactors);
    }

    void initVolumeUnits() {
        // Volume units (category 11) - names are ARB keys for localization
        // Metric units first
        addUnit(11, 1201, L"unitNameMilliliter", L"unitAbbreviationMilliliter", 1, false, false, true);
        addUnit(11, 1203, L"unitNameCubicCentimeter", L"unitAbbreviationCubicCentimeter", 2);
        addUnit(11, 1200, L"unitNameLiter", L"unitAbbreviationLiter", 3, false, true, false);
        addUnit(11, 1202, L"unitNameCubicMeter", L"unitAbbreviationCubicMeter", 4);

        // US customary units (cooking measures)
        addUnit(11, 1210, L"unitNameTeaspoonUS", L"unitAbbreviationTeaspoonUS", 5);
        addUnit(11, 1209, L"unitNameTablespoonUS", L"unitAbbreviationTablespoonUS", 6);
        addUnit(11, 1208, L"unitNameFluidOunceUS", L"unitAbbreviationFluidOunceUS", 7);
        addUnit(11, 1207, L"unitNameCupUS", L"unitAbbreviationCupUS", 8);
        addUnit(11, 1206, L"unitNamePintUS", L"unitAbbreviationPintUS", 9);
        addUnit(11, 1205, L"unitNameQuartUS", L"unitAbbreviationQuartUS", 10);
        addUnit(11, 1204, L"unitNameGallonUS", L"unitAbbreviationGallonUS", 11);

        // US customary units (cubic measures)
        addUnit(11, 1213, L"unitNameCubicInch", L"unitAbbreviationCubicInch", 12);
        addUnit(11, 1212, L"unitNameCubicFoot", L"unitAbbreviationCubicFoot", 13);
        addUnit(11, 1214, L"unitNameCubicYard", L"unitAbbreviationCubicYard", 14);

        // UK imperial units
        addUnit(11, 1216, L"unitNameTeaspoonUK", L"unitAbbreviationTeaspoonUK", 15);
        addUnit(11, 1217, L"unitNameTablespoonUK", L"unitAbbreviationTablespoonUK", 16);
        addUnit(11, 1218, L"unitNameFluidOunceUK", L"unitAbbreviationFluidOunceUK", 17);
        addUnit(11, 1219, L"unitNamePintUK", L"unitAbbreviationPintUK", 18);
        addUnit(11, 1223, L"unitNameQuartUK", L"unitAbbreviationQuartUK", 19);
        addUnit(11, 1224, L"unitNameGallonUK", L"unitAbbreviationGallonUK", 20);

        // Whimsical units (at the end)
        addUnit(11, 1220, L"unitNameCoffeeCup", L"unitAbbreviationCoffeeCup", 21, true);
        addUnit(11, 1221, L"unitNameBathtub", L"unitAbbreviationBathtub", 22, true);
        addUnit(11, 1222, L"unitNameSwimmingPool", L"unitAbbreviationSwimmingPool", 23, true);

        // Use automatic bidirectional conversion based on factors to cubic centimeters (base unit)
        // Factors are from original Windows Calculator code (cm³ = 1 as base)
        std::vector<std::pair<int, double>> volumeFactors;
        volumeFactors.push_back(std::make_pair(1201, 1.0));           // Milliliters (base)
        volumeFactors.push_back(std::make_pair(1203, 1.0));           // Cubic centimeters
        volumeFactors.push_back(std::make_pair(1200, 1000.0));        // Liters
        volumeFactors.push_back(std::make_pair(1202, 1000000.0));     // Cubic meters
        volumeFactors.push_back(std::make_pair(1210, 4.92892159375)); // US teaspoons
        volumeFactors.push_back(std::make_pair(1209, 14.78676478125));// US tablespoons
        volumeFactors.push_back(std::make_pair(1208, 29.5735295625)); // US fluid ounces
        volumeFactors.push_back(std::make_pair(1207, 236.588237));    // US cups
        volumeFactors.push_back(std::make_pair(1206, 473.176473));    // US pints
        volumeFactors.push_back(std::make_pair(1205, 946.352946));    // US quarts
        volumeFactors.push_back(std::make_pair(1204, 3785.411784));   // US gallons
        volumeFactors.push_back(std::make_pair(1213, 16.387064));     // Cubic inches
        volumeFactors.push_back(std::make_pair(1212, 28316.846592));  // Cubic feet
        volumeFactors.push_back(std::make_pair(1214, 764554.857984)); // Cubic yards
        volumeFactors.push_back(std::make_pair(1216, 5.91938802083333333333)); // UK teaspoons
        volumeFactors.push_back(std::make_pair(1217, 17.7581640625)); // UK tablespoons
        volumeFactors.push_back(std::make_pair(1218, 28.4130625));    // UK fluid ounces
        volumeFactors.push_back(std::make_pair(1219, 568.26125));     // UK pints
        volumeFactors.push_back(std::make_pair(1223, 1136.5225));     // UK quarts
        volumeFactors.push_back(std::make_pair(1224, 4546.09));       // UK gallons
        volumeFactors.push_back(std::make_pair(1220, 236.5882));      // Coffee cups (whimsical)
        volumeFactors.push_back(std::make_pair(1221, 378541.2));      // Bathtubs (whimsical)
        volumeFactors.push_back(std::make_pair(1222, 3750000000.0));  // Swimming pools (whimsical)
        addBidirectionalConversions(11, volumeFactors);
    }
};

// ============================================================================
// Unit Converter VM Callback Implementation
// ============================================================================

// ============================================================================
// Pluggable Currency Data Loader & Callback Implementation
// ============================================================================

struct CurrencyRecord {
    int id = 0;
    std::wstring code;
    std::wstring name;
    std::wstring country;
    std::wstring symbol;
    double ratePerBase = 1.0;
    bool isSource = false;
    bool isTarget = false;
};

class DynamicCurrencyDataLoader : public UnitConversionManager::IConverterDataLoader,
                                  public UnitConversionManager::ICurrencyConverterDataLoader {
public:
    void setData(const std::wstring& timestamp, const std::vector<CurrencyRecord>& records) {
        m_timestamp = timestamp;
        m_units.clear();
        m_symbolsById.clear();
        m_codesById.clear();
        m_ratiosById.clear();

        if (records.empty()) return;

        bool hasSource = false;
        bool hasTarget = false;
        for (const auto& rec : records) {
            if (rec.isSource) hasSource = true;
            if (rec.isTarget) hasTarget = true;
        }

        for (size_t i = 0; i < records.size(); ++i) {
            const auto& rec = records[i];
            bool src = hasSource ? rec.isSource : (i == 0);
            bool tgt = hasTarget ? rec.isTarget : (records.size() > 1 ? i == 1 : i == 0);
            UnitConversionManager::Unit unit(
                rec.id,
                rec.name,
                rec.country,
                rec.code,
                false /* isRtlLanguage */,
                src,
                tgt);
            m_units.push_back(unit);
            m_symbolsById[rec.id] = rec.symbol;
            m_codesById[rec.id] = rec.code;
        }

        for (size_t i = 0; i < records.size(); ++i) {
            for (size_t j = 0; j < records.size(); ++j) {
                double ratio = 1.0;
                if (i != j && records[i].ratePerBase > 0.0 && records[j].ratePerBase > 0.0) {
                    ratio = records[j].ratePerBase / records[i].ratePerBase;
                }
                m_ratiosById[records[i].id][m_units[j]] = UnitConversionManager::ConversionData(ratio, 0.0, false);
            }
        }
    }

    // IConverterDataLoader
    void LoadData() override {}

    std::vector<UnitConversionManager::Category> GetOrderedCategories() override {
        return {};
    }

    std::vector<UnitConversionManager::Unit> GetOrderedUnits(const UnitConversionManager::Category& c) override {
        if (c.id == UnitConverterDataLoader::kCurrencyCategoryId) {
            return m_units;
        }
        return {};
    }

    std::unordered_map<UnitConversionManager::Unit, UnitConversionManager::ConversionData, UnitConversionManager::UnitHash>
    LoadOrderedRatios(const UnitConversionManager::Unit& u) override {
        auto it = m_ratiosById.find(u.id);
        if (it != m_ratiosById.end()) {
            return it->second;
        }
        return {};
    }

    bool SupportsCategory(const UnitConversionManager::Category& target) override {
        return target.id == UnitConverterDataLoader::kCurrencyCategoryId && !m_units.empty();
    }

    // ICurrencyConverterDataLoader
    void SetViewModelCallback(const std::shared_ptr<UnitConversionManager::IViewModelCurrencyCallback>& callback) override {
        m_currencyCallback = callback;
    }

    std::pair<std::wstring, std::wstring>
    GetCurrencySymbols(_In_ const UnitConversionManager::Unit& unit1, _In_ const UnitConversionManager::Unit& unit2) override {
        auto it1 = m_symbolsById.find(unit1.id);
        auto it2 = m_symbolsById.find(unit2.id);
        return {
            it1 != m_symbolsById.end() ? it1->second : unit1.abbreviation,
            it2 != m_symbolsById.end() ? it2->second : unit2.abbreviation,
        };
    }

    std::pair<std::wstring, std::wstring>
    GetCurrencyRatioEquality(_In_ const UnitConversionManager::Unit& unit1, _In_ const UnitConversionManager::Unit& unit2) override {
        double ratio = 1.0;
        auto itFrom = m_ratiosById.find(unit1.id);
        if (itFrom != m_ratiosById.end()) {
            auto itTo = itFrom->second.find(unit2);
            if (itTo != itFrom->second.end()) {
                ratio = itTo->second.ratio;
            }
        }
        std::wostringstream oss;
        oss << std::fixed << std::setprecision(4) << ratio;
        std::wstring code1 = m_codesById.count(unit1.id) ? m_codesById[unit1.id] : unit1.abbreviation;
        std::wstring code2 = m_codesById.count(unit2.id) ? m_codesById[unit2.id] : unit2.abbreviation;
        std::wstring eq = L"1 " + code1 + L" = " + oss.str() + L" " + code2;
        return {eq, eq};
    }

    std::wstring GetCurrencyTimestamp() override {
        return m_timestamp;
    }

    std::future<bool> TryLoadDataFromCacheAsync() override {
        return std::async(std::launch::deferred, [hasData = !m_units.empty()] { return hasData; });
    }

    std::future<bool> TryLoadDataFromWebAsync() override {
        return std::async(std::launch::deferred, [hasData = !m_units.empty()] { return hasData; });
    }

    std::future<bool> TryLoadDataFromWebOverrideAsync() override {
        return std::async(std::launch::deferred, [hasData = !m_units.empty()] { return hasData; });
    }

private:
    std::wstring m_timestamp;
    std::vector<UnitConversionManager::Unit> m_units;
    std::unordered_map<int, std::wstring> m_symbolsById;
    std::unordered_map<int, std::wstring> m_codesById;
    std::unordered_map<int, std::unordered_map<UnitConversionManager::Unit, UnitConversionManager::ConversionData, UnitConversionManager::UnitHash>> m_ratiosById;
    std::shared_ptr<UnitConversionManager::IViewModelCurrencyCallback> m_currencyCallback;
};

class CurrencyVMCallbackImpl : public UnitConversionManager::IViewModelCurrencyCallback {
public:
    std::wstring fromSymbol;
    std::wstring toSymbol;
    std::wstring ratioEquality;
    std::wstring timestamp;

    void CurrencyDataLoadFinished(bool /*didLoad*/) override {}
    void CurrencySymbolsCallback(_In_ const std::wstring& fromSym, _In_ const std::wstring& toSym) override {
        fromSymbol = fromSym;
        toSymbol = toSym;
    }
    void CurrencyRatiosCallback(_In_ const std::wstring& ratioEq, _In_ const std::wstring& /*accRatioEq*/) override {
        ratioEquality = ratioEq;
    }
    void CurrencyTimestampCallback(_In_ const std::wstring& ts, bool /*isWeekOldData*/) override {
        timestamp = ts;
    }
    void NetworkBehaviorChanged(_In_ int /*newBehavior*/) override {}
};

struct UnitConverterInstance;

class UnitConverterVMCallbackImpl : public UnitConversionManager::IUnitConverterVMCallback {
public:
    std::wstring fromValue;
    std::wstring toValue;
    std::vector<std::tuple<std::wstring, UnitConversionManager::Unit>> suggestedValues;
    UnitConverterInstance* parentInstance = nullptr;

    void DisplayCallback(const std::wstring& from, const std::wstring& to) override;
    void SuggestedValueCallback(const std::vector<std::tuple<std::wstring, UnitConversionManager::Unit>>& suggestedValues) override {
        this->suggestedValues = suggestedValues;
    }
    void MaxDigitsReached() override;
};

// ============================================================================
// Unit Converter Instance Structure
// ============================================================================

struct UnitConverterInstance {
    std::shared_ptr<UnitConversionManager::UnitConverter> converter;
    std::shared_ptr<UnitConverterDataLoader> dataLoader;
    std::shared_ptr<DynamicCurrencyDataLoader> currencyDataLoader;
    std::shared_ptr<UnitConverterVMCallbackImpl> callback;
    std::shared_ptr<CurrencyVMCallbackImpl> currencyCallback;
    std::vector<UnitConversionManager::Category> categories;
    std::vector<UnitConversionManager::Unit> currentUnits;
    int currentCategoryId = -1;
    int fromUnitId = -1;
    int toUnitId = -1;
    std::unordered_map<int, int> unitOrderMap; // Map unit ID to order (weight)
    std::unordered_map<int, std::wstring> unitAccessibleNameMap; // Map unit ID to accessible name
    std::unordered_map<int, bool> unitIsConversionSourceMap; // Map unit ID to isConversionSource
    std::unordered_map<int, bool> unitIsConversionTargetMap; // Map unit ID to isConversionTarget

    // UnitConverter callbacks
    void* callbackUserData = nullptr;
    UnitConverterDisplayCallback onDisplay = nullptr;
    UnitConverterMaxDigitsCallback onMaxDigits = nullptr;
};

void UnitConverterVMCallbackImpl::DisplayCallback(const std::wstring& from, const std::wstring& to) {
    fromValue = from;
    toValue = to;
    if (parentInstance && parentInstance->onDisplay) {
        std::string fromUtf8 = wstring_to_utf8(from);
        std::string toUtf8 = wstring_to_utf8(to);
        parentInstance->onDisplay(fromUtf8.c_str(), toUtf8.c_str(), parentInstance->callbackUserData);
    }
}

void UnitConverterVMCallbackImpl::MaxDigitsReached() {
    if (parentInstance && parentInstance->onMaxDigits) {
        parentInstance->onMaxDigits(parentInstance->callbackUserData);
    }
}

// ============================================================================
// Unit Converter Functions Implementation
// ============================================================================

UnitConverterInstance* unit_converter_create(void) {
    auto instance = new UnitConverterInstance();

    instance->dataLoader = std::make_shared<UnitConverterDataLoader>();
    instance->currencyDataLoader = std::make_shared<DynamicCurrencyDataLoader>();
    instance->callback = std::make_shared<UnitConverterVMCallbackImpl>();
    instance->callback->parentInstance = instance;
    instance->currencyCallback = std::make_shared<CurrencyVMCallbackImpl>();
    instance->converter = std::make_shared<UnitConversionManager::UnitConverter>(
        instance->dataLoader, instance->currencyDataLoader);

    instance->converter->Initialize();
    instance->converter->SetViewModelCallback(instance->callback);
    instance->converter->SetViewModelCurrencyCallback(instance->currencyCallback);

    instance->categories = instance->converter->GetCategories();

    // Set default category
    if (!instance->categories.empty()) {
        instance->currentCategoryId = instance->categories[0].id;
        auto [units, fromUnit, toUnit] = instance->converter->SetCurrentCategory(instance->categories[0]);
        instance->currentUnits = units;
        instance->fromUnitId = fromUnit.id;
        instance->toUnitId = toUnit.id;
        
        // Populate unit property maps
        for (const auto& unit : instance->currentUnits) {
            // For now, we'll set order based on the index in the vector
            instance->unitOrderMap[unit.id] = static_cast<int>(&unit - &instance->currentUnits[0]);
            instance->unitAccessibleNameMap[unit.id] = unit.name;
            instance->unitIsConversionSourceMap[unit.id] = unit.isConversionSource;
            instance->unitIsConversionTargetMap[unit.id] = unit.isConversionTarget;
        }
    }

    return instance;
}

void unit_converter_destroy(UnitConverterInstance* instance) {
    delete instance;
}

int unit_converter_get_category_count(UnitConverterInstance* instance) {
    if (instance) {
        return static_cast<int>(instance->categories.size());
    }
    return 0;
}

int unit_converter_get_category_name(UnitConverterInstance* instance, int index, char* buffer, int buffer_size) {
    if (!instance || index < 0 || index >= static_cast<int>(instance->categories.size())) {
        return -1;
    }

    std::string utf8 = wstring_to_utf8(instance->categories[index].name);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

int unit_converter_get_category_id(UnitConverterInstance* instance, int index) {
    if (!instance || index < 0 || index >= static_cast<int>(instance->categories.size())) {
        return -1;
    }
    return instance->categories[index].id;
}

int unit_converter_category_supports_negative(UnitConverterInstance* instance, int index) {
    if (!instance || index < 0 || index >= static_cast<int>(instance->categories.size())) {
        return 0;
    }
    return instance->categories[index].supportsNegative ? 1 : 0;
}

int unit_converter_current_category_supports_negative(UnitConverterInstance* instance) {
    if (!instance || !instance->converter) return 0;
    return instance->converter->GetCurrentCategory().supportsNegative ? 1 : 0;
}

void unit_converter_set_category(UnitConverterInstance* instance, int category_id) {
    if (!instance || !instance->converter) return;

    for (const auto& cat : instance->categories) {
        if (cat.id == category_id) {
            instance->currentCategoryId = category_id;
            auto [units, fromUnit, toUnit] = instance->converter->SetCurrentCategory(cat);
            instance->currentUnits = units;
            instance->fromUnitId = fromUnit.id;
            instance->toUnitId = toUnit.id;
            
            // Clear and repopulate unit property maps
            instance->unitOrderMap.clear();
            instance->unitAccessibleNameMap.clear();
            instance->unitIsConversionSourceMap.clear();
            instance->unitIsConversionTargetMap.clear();
            
            for (const auto& unit : instance->currentUnits) {
                // For now, we'll set order based on the index in the vector
                instance->unitOrderMap[unit.id] = static_cast<int>(&unit - &instance->currentUnits[0]);
                instance->unitAccessibleNameMap[unit.id] = unit.name;
                instance->unitIsConversionSourceMap[unit.id] = unit.isConversionSource;
                instance->unitIsConversionTargetMap[unit.id] = unit.isConversionTarget;
            }
            if (fromUnit.id != -1 && toUnit.id != -1) {
                instance->converter->SetCurrentUnitTypes(fromUnit, toUnit);
            }
            break;
        }
    }
}

int unit_converter_get_current_category(UnitConverterInstance* instance) {
    if (instance) {
        return instance->currentCategoryId;
    }
    return -1;
}

int unit_converter_get_unit_count(UnitConverterInstance* instance) {
    if (instance) {
        return static_cast<int>(instance->currentUnits.size());
    }
    return 0;
}

int unit_converter_get_unit_name(UnitConverterInstance* instance, int index, char* buffer, int buffer_size) {
    if (!instance || index < 0 || index >= static_cast<int>(instance->currentUnits.size())) {
        return -1;
    }

    std::string utf8 = wstring_to_utf8(instance->currentUnits[index].name);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

int unit_converter_get_unit_abbreviation(UnitConverterInstance* instance, int index, char* buffer, int buffer_size) {
    if (!instance || index < 0 || index >= static_cast<int>(instance->currentUnits.size())) {
        return -1;
    }

    std::string utf8 = wstring_to_utf8(instance->currentUnits[index].abbreviation);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

int unit_converter_get_unit_id(UnitConverterInstance* instance, int index) {
    if (!instance || index < 0 || index >= static_cast<int>(instance->currentUnits.size())) {
        return -1;
    }
    return instance->currentUnits[index].id;
}

int unit_converter_is_unit_whimsical(UnitConverterInstance* instance, int index) {
    if (!instance || index < 0 || index >= static_cast<int>(instance->currentUnits.size())) {
        return 0;
    }
    return instance->currentUnits[index].isWhimsical ? 1 : 0;
}

int unit_converter_get_unit_order(UnitConverterInstance* instance, int index) {
    if (!instance || index < 0 || index >= static_cast<int>(instance->currentUnits.size())) {
        return -1;
    }
    int unitId = instance->currentUnits[index].id;
    if (instance->unitOrderMap.find(unitId) != instance->unitOrderMap.end()) {
        return instance->unitOrderMap[unitId];
    }
    return index; // Fallback to index if order not found
}

int unit_converter_get_unit_accessible_name(UnitConverterInstance* instance, int index, char* buffer, int buffer_size) {
    if (!instance || index < 0 || index >= static_cast<int>(instance->currentUnits.size())) {
        return -1;
    }
    int unitId = instance->currentUnits[index].id;
    std::wstring accessibleName;
    if (instance->unitAccessibleNameMap.find(unitId) != instance->unitAccessibleNameMap.end()) {
        accessibleName = instance->unitAccessibleNameMap[unitId];
    } else {
        accessibleName = instance->currentUnits[index].name; // Fallback to name
    }
    std::string utf8 = wstring_to_utf8(accessibleName);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

int unit_converter_is_unit_conversion_source(UnitConverterInstance* instance, int index) {
    if (!instance || index < 0 || index >= static_cast<int>(instance->currentUnits.size())) {
        return 0;
    }
    int unitId = instance->currentUnits[index].id;
    if (instance->unitIsConversionSourceMap.find(unitId) != instance->unitIsConversionSourceMap.end()) {
        return instance->unitIsConversionSourceMap[unitId] ? 1 : 0;
    }
    return instance->currentUnits[index].isConversionSource ? 1 : 0; // Fallback to unit property
}

int unit_converter_is_unit_conversion_target(UnitConverterInstance* instance, int index) {
    if (!instance || index < 0 || index >= static_cast<int>(instance->currentUnits.size())) {
        return 0;
    }
    int unitId = instance->currentUnits[index].id;
    if (instance->unitIsConversionTargetMap.find(unitId) != instance->unitIsConversionTargetMap.end()) {
        return instance->unitIsConversionTargetMap[unitId] ? 1 : 0;
    }
    return instance->currentUnits[index].isConversionTarget ? 1 : 0; // Fallback to unit property
}

void unit_converter_set_from_unit(UnitConverterInstance* instance, int unit_id) {
    if (!instance || !instance->converter) return;

    for (const auto& unit : instance->currentUnits) {
        if (unit.id == unit_id) {
            instance->fromUnitId = unit_id;
            // Find the current "to" unit
            for (const auto& toUnit : instance->currentUnits) {
                if (toUnit.id == instance->toUnitId) {
                    instance->converter->SetCurrentUnitTypes(unit, toUnit);
                    break;
                }
            }
            break;
        }
    }
}

void unit_converter_set_to_unit(UnitConverterInstance* instance, int unit_id) {
    if (!instance || !instance->converter) return;

    for (const auto& unit : instance->currentUnits) {
        if (unit.id == unit_id) {
            instance->toUnitId = unit_id;
            // Find the current "from" unit
            for (const auto& fromUnit : instance->currentUnits) {
                if (fromUnit.id == instance->fromUnitId) {
                    instance->converter->SetCurrentUnitTypes(fromUnit, unit);
                    break;
                }
            }
            break;
        }
    }
}

int unit_converter_get_from_unit(UnitConverterInstance* instance) {
    if (instance) {
        return instance->fromUnitId;
    }
    return -1;
}

int unit_converter_get_to_unit(UnitConverterInstance* instance) {
    if (instance) {
        return instance->toUnitId;
    }
    return -1;
}

void unit_converter_swap_units(UnitConverterInstance* instance) {
    if (!instance || !instance->converter) return;

    int temp = instance->fromUnitId;
    instance->fromUnitId = instance->toUnitId;
    instance->toUnitId = temp;

    std::wstring newFromValue = (instance->callback && !instance->callback->toValue.empty())
        ? instance->callback->toValue
        : L"0";
    instance->converter->SwitchActive(newFromValue);
    instance->converter->Calculate();
}

int unit_converter_is_switched_active(UnitConverterInstance* instance) {
    if (!instance || !instance->converter) return 0;
    return instance->converter->IsSwitchedActive() ? 1 : 0;
}

int unit_converter_save_user_preferences(UnitConverterInstance* instance, char* buffer, int buffer_size) {
    if (!instance || !instance->converter) return -1;
    std::wstring prefs = instance->converter->SaveUserPreferences();
    std::string utf8 = wstring_to_utf8(prefs);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

void unit_converter_restore_user_preferences(UnitConverterInstance* instance, const char* preferences) {
    if (!instance || !instance->converter || !preferences) return;

    std::wstring wprefs = utf8_to_wstring(preferences);
    instance->converter->RestoreUserPreferences(wprefs);

    auto restoredCat = instance->converter->GetCurrentCategory();
    instance->currentCategoryId = restoredCat.id;
    auto [units, fromUnit, toUnit] = instance->converter->SetCurrentCategory(restoredCat);
    instance->currentUnits = units;
    instance->fromUnitId = fromUnit.id;
    instance->toUnitId = toUnit.id;

    instance->unitOrderMap.clear();
    instance->unitAccessibleNameMap.clear();
    instance->unitIsConversionSourceMap.clear();
    instance->unitIsConversionTargetMap.clear();
    for (const auto& unit : instance->currentUnits) {
        instance->unitOrderMap[unit.id] = static_cast<int>(&unit - &instance->currentUnits[0]);
        instance->unitAccessibleNameMap[unit.id] = unit.name;
        instance->unitIsConversionSourceMap[unit.id] = unit.isConversionSource;
        instance->unitIsConversionTargetMap[unit.id] = unit.isConversionTarget;
    }

    instance->converter->Calculate();
}

void unit_converter_set_callback_user_data(UnitConverterInstance* instance, void* user_data) {
    if (instance) {
        instance->callbackUserData = user_data;
    }
}

void unit_converter_set_display_callback(UnitConverterInstance* instance, UnitConverterDisplayCallback callback) {
    if (instance) {
        instance->onDisplay = callback;
    }
}

void unit_converter_set_max_digits_callback(UnitConverterInstance* instance, UnitConverterMaxDigitsCallback callback) {
    if (instance) {
        instance->onMaxDigits = callback;
    }
}

int unit_converter_set_currency_data(UnitConverterInstance* instance, const char* json_data) {
    if (!instance || !instance->converter || !instance->dataLoader || !instance->currencyDataLoader || !json_data) {
        return -1;
    }

    JsonReader reader{json_data, std::strlen(json_data), 0};
    if (!reader.consume('{')) return -2;

    std::string timestamp;
    std::vector<CurrencyRecord> records;
    int nextAutoId = 2000;

    if (!reader.consume('}')) {
        do {
            std::string key;
            if (!reader.parseString(key) || !reader.consume(':')) return -3;
            if (key == "timestamp") {
                if (!reader.parseString(timestamp)) return -3;
            } else if (key == "currencies") {
                if (!reader.consume('[')) return -4;
                if (!reader.consume(']')) {
                    do {
                        if (!reader.consume('{')) return -4;
                        CurrencyRecord rec;
                        rec.id = nextAutoId++;
                        if (!reader.consume('}')) {
                            do {
                                std::string ckey;
                                if (!reader.parseString(ckey) || !reader.consume(':')) return -4;
                                if (ckey == "id") {
                                    if (!reader.parseInt(rec.id)) return -4;
                                } else if (ckey == "code") {
                                    std::string s;
                                    if (!reader.parseString(s)) return -4;
                                    rec.code = utf8_to_wstring(s);
                                } else if (ckey == "name") {
                                    std::string s;
                                    if (!reader.parseString(s)) return -4;
                                    rec.name = utf8_to_wstring(s);
                                } else if (ckey == "country") {
                                    std::string s;
                                    if (!reader.parseString(s)) return -4;
                                    rec.country = utf8_to_wstring(s);
                                } else if (ckey == "symbol") {
                                    std::string s;
                                    if (!reader.parseString(s)) return -4;
                                    rec.symbol = utf8_to_wstring(s);
                                } else if (ckey == "rate") {
                                    if (!reader.parseDouble(rec.ratePerBase)) return -4;
                                } else if (ckey == "isSource") {
                                    if (!reader.parseBool(rec.isSource)) return -4;
                                } else if (ckey == "isTarget") {
                                    if (!reader.parseBool(rec.isTarget)) return -4;
                                } else {
                                    if (!reader.skipValue()) return -4;
                                }
                            } while (reader.consume(','));
                            if (!reader.consume('}')) return -4;
                        }
                        if (rec.symbol.empty()) rec.symbol = rec.code;
                        if (rec.name.empty()) rec.name = rec.code;
                        if (rec.country.empty()) rec.country = rec.code;
                        if (rec.ratePerBase > 0.0) {
                            records.push_back(std::move(rec));
                        }
                    } while (reader.consume(','));
                    if (!reader.consume(']')) return -4;
                }
            } else {
                if (!reader.skipValue()) return -3;
            }
        } while (reader.consume(','));
        if (!reader.consume('}')) return -3;
    }

    std::wstring wts = utf8_to_wstring(timestamp);
    instance->currencyDataLoader->setData(wts, records);
    instance->dataLoader->setCurrencyEnabled(!records.empty());
    if (instance->currencyCallback) {
        instance->currencyCallback->timestamp = wts;
    }

    int prevCategoryId = instance->currentCategoryId;
    instance->converter->ResetCategoriesAndRatios();
    instance->categories = instance->converter->GetCategories();

    // Re-sync current category state (stay on previous category if still valid)
    bool foundPrev = false;
    for (const auto& cat : instance->categories) {
        if (cat.id == prevCategoryId) {
            unit_converter_set_category(instance, prevCategoryId);
            foundPrev = true;
            break;
        }
    }
    if (!foundPrev && !instance->categories.empty()) {
        unit_converter_set_category(instance, instance->categories[0].id);
    }

    return static_cast<int>(records.size());
}

int unit_converter_get_currency_symbols(UnitConverterInstance* instance, char* from_buffer, int from_buffer_size, char* to_buffer, int to_buffer_size) {
    if (!instance || !instance->currencyCallback) return -1;
    std::string fromUtf8 = wstring_to_utf8(instance->currencyCallback->fromSymbol);
    std::string toUtf8 = wstring_to_utf8(instance->currencyCallback->toSymbol);
    int r1 = copy_to_buffer(fromUtf8, from_buffer, from_buffer_size);
    int r2 = copy_to_buffer(toUtf8, to_buffer, to_buffer_size);
    return (r1 >= 0 && r2 >= 0) ? 0 : -1;
}

int unit_converter_get_currency_ratio_equality(UnitConverterInstance* instance, char* buffer, int buffer_size) {
    if (!instance || !instance->currencyCallback) return -1;
    std::string utf8 = wstring_to_utf8(instance->currencyCallback->ratioEquality);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

int unit_converter_get_currency_timestamp(UnitConverterInstance* instance, char* buffer, int buffer_size) {
    if (!instance || !instance->currencyDataLoader) return -1;
    std::string utf8 = wstring_to_utf8(instance->currencyDataLoader->GetCurrencyTimestamp());
    return copy_to_buffer(utf8, buffer, buffer_size);
}

void unit_converter_send_command(UnitConverterInstance* instance, CalculatorCommand command) {
    if (!instance || !instance->converter) return;

    UnitConversionManager::Command cmd;
    switch (command) {
        case 0: cmd = UnitConversionManager::Command::Zero; break;
        case 1: cmd = UnitConversionManager::Command::One; break;
        case 2: cmd = UnitConversionManager::Command::Two; break;
        case 3: cmd = UnitConversionManager::Command::Three; break;
        case 4: cmd = UnitConversionManager::Command::Four; break;
        case 5: cmd = UnitConversionManager::Command::Five; break;
        case 6: cmd = UnitConversionManager::Command::Six; break;
        case 7: cmd = UnitConversionManager::Command::Seven; break;
        case 8: cmd = UnitConversionManager::Command::Eight; break;
        case 9: cmd = UnitConversionManager::Command::Nine; break;
        case 10: cmd = UnitConversionManager::Command::Decimal; break;
        case 11: cmd = UnitConversionManager::Command::Negate; break;
        case 12: cmd = UnitConversionManager::Command::Backspace; break;
        case 13: cmd = UnitConversionManager::Command::Clear; break;
        case 14: cmd = UnitConversionManager::Command::Reset; break;
        default: cmd = UnitConversionManager::Command::None; break;
    }

    instance->converter->SendCommand(cmd);
}

int unit_converter_get_from_value(UnitConverterInstance* instance, char* buffer, int buffer_size) {
    if (!instance || !instance->callback) return -1;

    std::string utf8 = wstring_to_utf8(instance->callback->fromValue);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

int unit_converter_get_to_value(UnitConverterInstance* instance, char* buffer, int buffer_size) {
    if (!instance || !instance->callback) return -1;

    std::string utf8 = wstring_to_utf8(instance->callback->toValue);
    return copy_to_buffer(utf8, buffer, buffer_size);
}

void unit_converter_reset(UnitConverterInstance* instance) {
    if (instance && instance->converter) {
        instance->converter->SendCommand(UnitConversionManager::Command::Reset);
    }
}

// ============================================================================
// Backward Compatibility (old function names)
// ============================================================================

// These are kept for backward compatibility with existing code
CalculatorInstance* calculator_init() {
    return calculator_create();
}

void calculator_free(CalculatorInstance* instance) {
    calculator_destroy(instance);
}

int calculator_get_result_length(CalculatorInstance* instance) {
    if (!instance || !instance->display) return -1;
    return static_cast<int>(wstring_to_utf8(instance->display->primaryDisplay).length());
}

int calculator_get_result(CalculatorInstance* instance, char* buffer, int buffer_size) {
    return calculator_get_primary_display(instance, buffer, buffer_size);
}

// ============================================================================
// Suggested Values Functions (from CalculateSuggested)
// ============================================================================

int unit_converter_get_suggested_count(UnitConverterInstance* instance) {
    if (!instance) {
        return -1;
    }
    if (!instance->callback) {
        return -2;
    }
    return static_cast<int>(instance->callback->suggestedValues.size());
}

int unit_converter_get_suggested_value(UnitConverterInstance* instance, int index, char* value_buffer, int value_buffer_size, char* unit_buffer, int unit_buffer_size) {
    if (!instance) return -1;
    if (!instance->callback) return -2;
    if (!value_buffer || value_buffer_size <= 0) return -3;
    if (!unit_buffer || unit_buffer_size <= 0) return -4;

    const auto& suggested = instance->callback->suggestedValues;
    if (index < 0 || index >= static_cast<int>(suggested.size())) {
        return -5;  // Index out of range
    }

    const auto& [valueStr, unit] = suggested[index];

    // Convert value to UTF-8
    std::string valueUtf8 = wstring_to_utf8(valueStr);
    if (valueUtf8.empty() && !valueStr.empty()) {
        return -6;  // Conversion failed
    }
    int valueLen = copy_to_buffer(valueUtf8, value_buffer, value_buffer_size);
    if (valueLen < 0) return -7;

    // Convert unit name to UTF-8
    std::string unitUtf8 = wstring_to_utf8(unit.name);
    if (unitUtf8.empty() && !unit.name.empty()) {
        return -8;  // Conversion failed
    }
    int unitLen = copy_to_buffer(unitUtf8, unit_buffer, unit_buffer_size);
    if (unitLen < 0) return -9;

    // Return unit ID on success (>= 0)
    return unit.id;
}

// ============================================================================
// Bit Position Toggle Command Helper
// ============================================================================

CalculatorCommand calc_cmd_binpos(int n) {
    return static_cast<CalculatorCommand>(700 + n);
}

// ============================================================================
// ICalcDisplay Callback Registration Functions
// ============================================================================

void calculator_set_callback_user_data(CalculatorInstance* instance, void* user_data) {
    if (instance) {
        instance->callbackUserData = user_data;
    }
}

void calculator_set_primary_display_callback(CalculatorInstance* instance, CalcDisplaySetPrimaryDisplayCallback callback) {
    if (instance) {
        instance->onSetPrimaryDisplay = callback;
    }
}

void calculator_set_is_in_error_callback(CalculatorInstance* instance, CalcDisplaySetIsInErrorCallback callback) {
    if (instance) {
        instance->onSetIsInError = callback;
    }
}

void calculator_set_expression_callback(CalculatorInstance* instance, CalcDisplaySetExpressionCallback callback) {
    if (instance) {
        instance->onSetExpression = callback;
    }
}

void calculator_set_expression_tokens_callback(CalculatorInstance* instance, CalcDisplaySetExpressionTokensCallback callback) {
    if (instance) {
        instance->onSetExpressionTokens = callback;
    }
}

void calculator_set_parenthesis_callback(CalculatorInstance* instance, CalcDisplaySetParenthesisCallback callback) {
    if (instance) {
        instance->onSetParenthesis = callback;
    }
}

void calculator_set_no_right_paren_callback(CalculatorInstance* instance, CalcDisplayOnNoRightParenAddedCallback callback) {
    if (instance) {
        instance->onNoRightParenAdded = callback;
    }
}

void calculator_set_max_digits_callback(CalculatorInstance* instance, CalcDisplayMaxDigitsReachedCallback callback) {
    if (instance) {
        instance->onMaxDigitsReached = callback;
    }
}

void calculator_set_binary_operator_callback(CalculatorInstance* instance, CalcDisplayBinaryOperatorReceivedCallback callback) {
    if (instance) {
        instance->onBinaryOperatorReceived = callback;
    }
}

void calculator_set_history_item_added_callback(CalculatorInstance* instance, CalcDisplayOnHistoryItemAddedCallback callback) {
    if (instance) {
        instance->onHistoryItemAdded = callback;
    }
}

void calculator_set_memorized_numbers_callback(CalculatorInstance* instance, CalcDisplaySetMemorizedNumbersCallback callback) {
    if (instance) {
        instance->onSetMemorizedNumbers = callback;
    }
}

void calculator_set_memory_item_changed_callback(CalculatorInstance* instance, CalcDisplayMemoryItemChangedCallback callback) {
    if (instance) {
        instance->onMemoryItemChanged = callback;
    }
}

void calculator_set_input_changed_callback(CalculatorInstance* instance, CalcDisplayInputChangedCallback callback) {
    if (instance) {
        instance->onInputChanged = callback;
    }
}

void calculator_set_all_callbacks(CalculatorInstance* instance, const CalcDisplayCallbacks* callbacks) {
    if (!instance || !callbacks) return;

    instance->onSetPrimaryDisplay = callbacks->onSetPrimaryDisplay;
    instance->onSetIsInError = callbacks->onSetIsInError;
    instance->onSetExpression = callbacks->onSetExpression;
    instance->onSetParenthesis = callbacks->onSetParenthesis;
    instance->onNoRightParenAdded = callbacks->onNoRightParenAdded;
    instance->onMaxDigitsReached = callbacks->onMaxDigitsReached;
    instance->onBinaryOperatorReceived = callbacks->onBinaryOperatorReceived;
    instance->onHistoryItemAdded = callbacks->onHistoryItemAdded;
    instance->onSetMemorizedNumbers = callbacks->onSetMemorizedNumbers;
    instance->onMemoryItemChanged = callbacks->onMemoryItemChanged;
    instance->onInputChanged = callbacks->onInputChanged;
}