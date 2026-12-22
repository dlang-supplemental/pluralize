# pluralize

Small, dependency-free D library for English pluralization in UI text, for example `1 condition` vs `2 conditions`.

```d
import pluralize;

pluralize(1, "condition");        // "1 condition"
pluralize(2, "condition");        // "2 conditions"
pluralize(1, "helper alert");     // "1 helper alert"
pluralize(3, "helper alert");     // "3 helper alerts"
pluralWord(2, "child");           // "children"
pluralize(4, "child", "kids");    // "4 kids" (explicit plural)

PluralOptions o;
o.groupThousands = true;
pluralize(1234567, "file", null, o); // "1,234,567 files"
```

Rules covered: regular `-s`, sibilant `-es` (`box` -> `boxes`), consonant+`y` -> `-ies`, consonant+`o` -> `-oes` (with exceptions such as `photos`), `-f`/`-fe` -> `-ves`, common irregulars (`person` -> `people`), invariant words (`sheep`, `series`), and ALL-CAPS / Capitalized casing. For short noun phrases the last word is pluralized (`helper alert` -> `helper alerts`). `-1` counts as singular.

## Build and test

```
dub test --compiler=ldc2
```

## Publishing

The package is laid out for DUB and can be published with `dubx publish`. It has not been published, and no remote repository has been created yet.

## License

BSL-1.0
