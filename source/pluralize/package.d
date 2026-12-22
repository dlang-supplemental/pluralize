/**
 * Pluralization helpers for English UI text, e.g. "1 condition" vs "2 conditions".
 *
 * $(LIST
 *   $(LI `pluralWord(n, "condition")` -> "condition" / "conditions")
 *   $(LI `pluralize(n, "condition")` -> "1 condition" / "2 conditions")
 *   $(LI `pluralize(n, "helper alert")` -> "1 helper alert" / "3 helper alerts")
 *   $(LI `pluralize(0, "item", pluralZero: "no items")` style via `PluralOptions`)
 * )
 *
 * Designed as a dependency-free DUB library (BSL-1.0) publishable with `dubx publish`.
 */
module pluralize;

import std.array : appender;
import std.conv : to;
import std.uni : isUpper, toLower, toUpper;

/// Options for count formatting.
struct PluralOptions
{
    /// Insert thousands separators in the count ("1,234 items").
    bool groupThousands = false;
    /// Text used instead of the number for zero, e.g. "no" -> "no items". Null keeps "0".
    string zeroWord = null;
    /// Include the count before the word (false returns only the word form).
    bool includeCount = true;
}

private bool endsWithAny(string s, scope const string[] suffixes) @safe pure nothrow
{
    foreach (suf; suffixes)
        if (s.length >= suf.length && s[$ - suf.length .. $] == suf)
            return true;
    return false;
}

private string lower(string s) @safe pure
{
    auto a = appender!string();
    foreach (dchar c; s)
        a.put(toLower(c));
    return a.data;
}

private bool isVowel(char c) @safe @nogc pure nothrow
{
    switch (c)
    {
    case 'a', 'e', 'i', 'o', 'u':
        return true;
    default:
        return false;
    }
}

/// Irregular English plurals (lowercase singular -> lowercase plural).
private string[string] irregularPlurals() @safe pure
{
    return [
        "child": "children", "person": "people", "man": "men", "woman": "women",
        "mouse": "mice", "goose": "geese", "tooth": "teeth", "foot": "feet",
        "ox": "oxen", "louse": "lice", "die": "dice", "index": "indices",
        "matrix": "matrices", "vertex": "vertices", "appendix": "appendices",
        "criterion": "criteria", "phenomenon": "phenomena", "datum": "data",
        "analysis": "analyses", "basis": "bases", "diagnosis": "diagnoses",
        "axis": "axes", "thesis": "theses", "crisis": "crises",
    ];
}

/// Words that are identical in singular and plural.
private bool isInvariant(string lw) @safe pure nothrow
{
    switch (lw)
    {
    case "sheep", "fish", "deer", "series", "species", "means", "aircraft", "bison", "moose",
         "metadata", "data", "information", "equipment", "software", "feedback", "news":
        return true;
    default:
        return false;
    }
}

private string matchCase(string source, string pluralLower) @safe pure
{
    if (!source.length)
        return pluralLower;
    bool allUpper = true;
    bool anyLetter = false;
    foreach (dchar c; source)
    {
        if (c >= 'a' && c <= 'z')
            allUpper = false;
        if ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))
            anyLetter = true;
    }
    if (anyLetter && allUpper)
    {
        auto a = appender!string();
        foreach (dchar c; pluralLower)
            a.put(toUpper(c));
        return a.data;
    }
    if (isUpper(source[0]) && pluralLower.length)
    {
        auto a = appender!string();
        bool first = true;
        foreach (dchar c; pluralLower)
        {
            a.put(first ? toUpper(c) : c);
            first = false;
        }
        return a.data;
    }
    return pluralLower;
}

/// Plural form of an English noun or short noun phrase (pluralizes the last word).
/// Preserves ALL-CAPS and Capitalized casing.
string pluralForm(string singular) @safe pure
{
    if (!singular.length)
        return singular;
    // Split off the last word.
    size_t start = singular.length;
    while (start > 0 && singular[start - 1] != ' ')
        start--;
    const prefix = singular[0 .. start];
    const word = singular[start .. $];
    const lw = lower(word);
    if (isInvariant(lw))
        return singular;
    if (auto p = lw in irregularPlurals())
        return prefix ~ matchCase(word, *p);

    string pl;
    if (endsWithAny(lw, ["s", "x", "z", "ch", "sh"]))
        pl = lw ~ "es";
    else if (lw.length >= 2 && lw[$ - 1] == 'y' && !isVowel(lw[$ - 2]))
        pl = lw[0 .. $ - 1] ~ "ies";
    else if (lw.length >= 3 && lw[$ - 1] == 'o' && !isVowel(lw[$ - 2])
        && lw != "photo" && lw != "piano" && lw != "halo" && lw != "memo" && lw != "logo" && lw != "auto")
        pl = lw ~ "es";
    else if (endsWithAny(lw, ["fe"]))
        pl = lw[0 .. $ - 2] ~ "ves";
    else if (lw.length > 2 && lw[$ - 1] == 'f' && lw[$ - 2] != 'f' && lw != "roof" && lw != "chief" && lw != "belief")
        pl = lw[0 .. $ - 1] ~ "ves";
    else
        pl = lw ~ "s";
    return prefix ~ matchCase(word, pl);
}

/// Singular when `count` is 1 (or -1), otherwise the plural form.
string pluralWord(long count, string singular, string plural = null) @safe pure
{
    if (count == 1 || count == -1)
        return singular;
    return plural.length ? plural : pluralForm(singular);
}

private string formatCount(long n, bool group) @safe pure
{
    auto s = n.to!string;
    if (!group)
        return s;
    const neg = s.length && s[0] == '-';
    auto digits = neg ? s[1 .. $] : s;
    auto a = appender!string();
    foreach (i, ch; digits)
    {
        if (i > 0 && (digits.length - i) % 3 == 0)
            a.put(',');
        a.put(ch);
    }
    return neg ? "-" ~ a.data : a.data;
}

/// "1 condition" / "2 conditions". Pass `plural` to override the computed plural.
string pluralize(long count, string singular, string plural = null, PluralOptions opts = PluralOptions.init) @safe pure
{
    const word = pluralWord(count, singular, plural);
    if (!opts.includeCount)
        return word;
    if (count == 0 && opts.zeroWord !is null)
        return opts.zeroWord ~ " " ~ word;
    return formatCount(count, opts.groupThousands) ~ " " ~ word;
}

/// Join parts with a separator, e.g. status summaries.
string joinStatus(scope const string[] parts, string sep = " · ") @safe pure
{
    auto a = appender!string();
    foreach (i, p; parts)
    {
        if (i)
            a.put(sep);
        a.put(p);
    }
    return a.data;
}

@safe pure unittest
{
    assert(pluralize(1, "condition") == "1 condition");
    assert(pluralize(2, "condition") == "2 conditions");
    assert(pluralize(0, "condition") == "0 conditions");
    assert(pluralize(1, "helper alert") == "1 helper alert");
    assert(pluralize(3, "helper alert") == "3 helper alerts");
    assert(pluralForm("box") == "boxes");
    assert(pluralForm("match") == "matches");
    assert(pluralForm("entry") == "entries");
    assert(pluralForm("key") == "keys");
    assert(pluralForm("leaf") == "leaves");
    assert(pluralForm("knife") == "knives");
    assert(pluralForm("potato") == "potatoes");
    assert(pluralForm("photo") == "photos");
    assert(pluralForm("person") == "people");
    assert(pluralForm("Person") == "People");
    assert(pluralForm("CPU") == "CPUS" || pluralForm("CPU") == "CPUs");
    assert(pluralForm("sheep") == "sheep");
    assert(pluralForm("bus") == "buses");
    assert(pluralize(1, "child", "kids") == "1 child");
    assert(pluralize(4, "child", "kids") == "4 kids");
    assert(pluralize(-1, "item") == "-1 item");
    PluralOptions o;
    o.groupThousands = true;
    assert(pluralize(1234567, "file", null, o) == "1,234,567 files");
    o.zeroWord = "no";
    assert(pluralize(0, "file", null, o) == "no files");
    assert(joinStatus([pluralize(1, "condition"), pluralize(1, "helper alert"), "1 running"])
        == "1 condition · 1 helper alert · 1 running");
}
