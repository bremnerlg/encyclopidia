// books.h: tokenisation shared by the books indexer and lookupd.
#pragma once
#include <string>
#include <vector>
#include "text.h"
#include "words.h"

namespace lk {

inline std::vector<std::string> fields(const std::string& s, char d = '\t') {
    std::vector<std::string> o;
    size_t a = 0;
    for (;;) { size_t b = s.find(d, a); o.push_back(s.substr(a, b == std::string::npos ? b : b - a)); if (b == std::string::npos) return o; a = b + 1; }
}

inline std::string unescape_nl(sv s) {
    std::string o;
    for (size_t i = 0; i < s.size(); i++) {
        if (s[i] == '\\' && i + 1 < s.size()) { o += s[i + 1] == 'n' ? '\n' : s[i + 1]; i++; }
        else o += s[i];
    }
    return o;
}

inline std::string stem_name(const std::string& lang) {
    return lang == "es" ? "spanish" : lang == "de" ? "german" : lang == "fr" ? "french" : lang == "pt" ? "portuguese" : "english";
}
inline std::string lang_prefix(const std::string& lang) {
    return lang == "es" ? "XES" : lang == "de" ? "XDE" : lang == "fr" ? "XFR" : lang == "pt" ? "XPT" : "";
}

inline std::vector<std::string> book_words(sv t) { return words(t); }

// Identifiers: names with an underscore, or letters mixed with digits (GPIO_FUNC5, x86, r0, 0x3ff44024).
inline bool is_identifier(const std::string& w) {
    bool a = false, d = false, u = false;
    for (unsigned char c : w) { a = a || isalpha(c); d = d || isdigit(c); u = u || c == '_'; }
    return w.size() > 2 && ((u && a) || (a && d));
}
inline std::vector<std::string> parts_of(const std::string& w) {
    std::vector<std::string> o;
    if (w.find('_') == std::string::npos) return o;
    for (auto& p : fields(w, '_')) if (p.size() > 1) o.push_back(p);
    return o;
}

}  // namespace lk
