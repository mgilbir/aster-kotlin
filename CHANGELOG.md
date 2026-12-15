# Changelog

Notable changes, newest first. The release workflow reads the section for the
version it is publishing and uses it as the release notes, so a version without a
section here does not get released.

## 0.7.2

Swift can use ktecma262, the ECMA-262 regular-expression engine Aster Vega runs on, through
`import AsterVega`: compile a pattern with a browser's semantics, validate a whole value with
`matchesEntirely`, and catch a syntax or step-limit error as a Swift `throw`. ktecma262 moves to 0.4.0
to make that safe.

**Numbered as a patch, but one change is source-incompatible from Swift.** Three ktecma262 types
that already crossed the boundary lose their `Ktecma262` prefix (below). SwiftPM's `from: "0.7.1"`
resolves to this release, so a Swift caller using one of the old names stops compiling on the next
package update. From Kotlin nothing changes: the API dumps are identical to v0.7.1's.

### Added

- **ktecma262 is exported from the `AsterVega` framework** (#624): `RegExp`, `MatchResult`, the two
  error types, and the rest of ktecma262's public API — URI coding, ECMA number formatting,
  identifier grammar. `RegExp` was reachable before, as `Ktecma262RegExp`, only because
  `VegaValue.Pattern` names it: undocumented, without the error types, and on 0.3.0 any error it
  raised terminated the process, so only `compileOrNull` was safe to call. A host
  that validates input gets the same answer as a browser's `new RegExp(p, "u")`, the Android build
  and a server, without linking a second Kotlin/Native framework, which would bring a second runtime
  and `RegExp` types unrelated to these. `RegExpTests` in the Swift package covers compiling with
  flags, `test`, `exec`'s UTF-16 offsets, `matchesEntirely`, and a syntax error and a step-limit
  error caught as Swift errors.

### Changed

- **ktecma262 0.4.0**, up from 0.3.0. It marks every function that can throw `@Throws`, which is what
  makes the export safe: before it, a `RegExpSyntaxError` or `RegExpStepLimitError` reaching Swift
  terminated the process instead of becoming a `throw`. It also adds `RegExp.matchesEntirely`, the
  whole-value check — which is why this does not add the `^(?:…)$` Swift helper #624 suggested:
  under `m` that wrapper stops meaning "the whole input".

### Breaking, from Swift

- Three ktecma262 types that already crossed the boundary, because an exported type mentions them,
  lose their prefix now that the module is exported: `Ktecma262RegExp` is `RegExp`,
  `Ktecma262MatchResult` is `MatchResult` and `Ktecma262Syntax` is `Syntax`. Their members are
  unchanged. Kotlin callers are unaffected.

## 0.7.1

Vega 6.4.0, and everything it added: the `isoweek` time unit and functions, the 37 easing curves,
`interpolateLinear`, `geoTranslate` and the `container:resize` event, each checked against
upstream. Four older defects the work turned up are fixed with it.

**Numbered as a patch, but not every change is compatible.** Four are source- or
binary-incompatible, taken from the API dumps against v0.7.0:

- `TimeInterval` has a new entry, `ISOWEEK`, so an exhaustive `when` over it no longer compiles.
- `EventConfig` has a new last property, `container`. Kotlin callers keep compiling, since it has a
  default; a JVM caller of the full constructor or of `copy` needs recompiling. From Swift, which has
  no default arguments, `EventConfig.init(...)` and `doCopy(...)` gain a `container:` label.
- `ExpressionScope` has a new method, `geoTranslate`, with a default. A Kotlin implementation is
  unaffected; a Swift type conforming to the protocol has to add it.

### Added

- **`isoweek`, the ISO 8601 week** (vega/vega#4320), everywhere upstream has it: as a `timeunit`
  unit, as the `isoweek()` and `utcisoweek()` expression functions, and as a unit for `timeOffset`,
  `timeSequence` and their UTC forms. Weeks start on Monday and week 1 holds the year's first
  Thursday, so 29 December 2014 is in 2015's week 1. With a `year`, the year is the ISO
  week-numbering year; without one it is 2015, a long ISO year whose week 53 exists, as upstream
  chose. `timeUnitSpecifier` labels them `W%V` and `%G W%V`. `%V`, the unit and the function share
  one implementation, `TimeUnits.isoWeek`, and `TimeInterval.ISOWEEK` steps Monday to Monday.
- **The 37 easing curves** (vega/vega#4316), `easeLinear` through `easeElasticInOut`, under d3's
  names and at d3's default parameters. They are transcribed from `d3-ease` operation for operation,
  and `UpstreamEaseVectorsTest` replays 362 of d3-ease's own test vectors against them: exactly
  for the curves that are arithmetic and `sqrt`, and to four ulps for the poly, sin, exp and elastic
  families. Those go through `pow`, `sin` and `cos`, which the JVM rounds differently from V8, and
  differently again on x86 and on ARM.
  `d3-ease` is now one of the d3 packages `scripts/record-upstream-vectors.sh` records.
- **`interpolateLinear(values, frac)`** (vega/vega#4316): an array read as evenly spaced control
  points, where `lerp` uses only its ends.
- **`geoTranslate(projection)`** (vega/vega#4313): a projection's translation, which a fitted map's
  pan and zoom start from.
- **The `container:resize` event source** (vega/vega#4318). The container is the surface the chart
  is drawn in, so a stream fires on the `ChartInputEvent.Resized` both hosts already send, by
  upstream's `ResizeObserver` rules: the first size is a baseline, and an unchanged or empty one fires
  nothing. `config.events.container` governs it like the other four keys, and a container event other
  than `resize` is reported as upstream reports it.

### Changed

- **The oracle is Vega 6.4.0**, up from 6.3.1; Vega-Lite stays at 6.4.3. Every reference in the
  corpus was regenerated from it, and none of the 260 Vega references moved except for its version
  stamp: nothing an existing fixture draws changed between the two releases.

- **An expression may not write an object key that shadows `Object.prototype`**, quoted or not, nor
  `then` (vega/vega#4317, #4331). `{"toString": 1}` and `{then: 1}` are refused with upstream's
  `Illegal property`. Nothing here can reach a prototype; a specification upstream refuses should
  not quietly draw.
- **A text binding drops event-handler properties.** A generic `bind` input passes its properties
  through as attributes, and since Vega 6.4.0 upstream drops any matching `/^on/i` with a warning
  rather than setting it. So does this, with the same warning and the same pattern.

### Fixed

- **A signal handler reading `containerSize()` sees the host's size.** Handlers were evaluated
  against a function table built without it, so `containerSize()` answered `[null, null]` in every
  handler whatever the host had said. That includes the `window:resize` handler Vega-Lite writes for
  `width: "container"`. The table is rebuilt when the size changes.
- **A `timeunit` `step` applies to `week`, `day`, `dayofyear` and `quarter`**, as it always did to
  the other units and as upstream's `getUnit` does. `["year", "week"]` at step 2 drew one-week
  buckets. Found by replaying vega-time's own `timeFloor` and `utcFloor` vectors against the
  transform's floor: all 90 of them, which `UpstreamTimeFloorVectorsTest` now does and nothing did
  before.
- **An unfitted `mercator` has d3's default scale**, `961 / tau`, rather than 150. `geoScale` on
  an `albersUsa` answers its scale rather than null.
- **An ordinal scale over a continuous scheme honours `count`**, as upstream has since 6.4.0
  (vega/vega#4270). `{"scheme": "blues", "count": 3}` over six values now reads three blues off the
  ramp and cycles them, where it used to sample one blue per value. With no `count` the domain's
  size is used as before, and a domain that is still empty gets five colours rather than none. The
  new fixture `an-ordinal-ramp-takes-its-count` also covers a signal inside a literal part of a
  domain union (vega/vega#4325), which this engine already resolved and upstream now does too.

### Internal

- **Two coverage gates were blind to the new functions and are widened.** `UpstreamSurfaceCoverageTest`
  scraped upstream's `functionContext` for literal entries and so could not see
  `...easeFunctions`; it now follows a spread to its source, and counts 159 of upstream's names where
  it counted 118. `scripts/capabilities.py` found registered functions by three spellings and missed
  two: a table like `Ease.functions`, and `dateField(map, "week", ...)`, which registers `utcweek`
  too. Widening that one found thirteen date functions already shipped and named nowhere in
  `SUPPORTED_FEATURES.md`: `hours`, `month`, and eleven of the `utc` twins.

## 0.7.0

Almost all of this release is about agreeing with upstream Vega and Vega-Lite in places nothing
compared before. Most of the changes are in what a specification may legally write and ordinary
charts rarely do: a value that isn't a number, a size or domain bound set by a signal nobody has
moved yet, a degenerate scale, a theme property that reaches further than it looked. The Vega differential grew from 198 fixtures to 260 and Vega-Lite from 283
to 332. Every one of them matches upstream. These gated fixtures are backed by report-only sweeps:
Vega-Lite's schema, compared by the Vega it compiles into; Vega's schema, compared by scene; 1,981
Vega-Lite specifications written by hand; the Deneb templates; and two sweeps that vary a
column's values or write into a chart's signals.

**This is a breaking release.** From Kotlin, these are source-incompatible (each is described in
its entry below):

- `BandScale.domain`, `PointScale.domain` and `OrdinalScale.domain` are `List<VegaValue>`, where
  they were `List<String>`. `BandScale.invert`, `BandScale.invertRange` and `PointScale.invert`
  answer `VegaValue`.
- `zindex` is a `Double` on `MarkSpec`, `AxisSpec`, `LegendSpec` and `TitleSpec`, where it was an
  `Int`.
- `MarkSpec.clip` is a `MarkClip` (`None`, `Rect`, `Signal` or `Shape`), where it was a `Boolean`.
  `MarkSpec.configAboveDefaults` and `configBelowDefaults` are gone.
- `ProjectionSpec.angle` and `ProjectionDefinition.angle` are gone.
- `GuideConfig.markDefaults` takes the mark type alone and answers a `VegaValue.Obj`.

Several model classes gained properties with defaults, which keeps Kotlin callers compiling. From
Swift, those initialisers' label lists change, since Objective-C has no default arguments:
`AxisSpec`, `LegendSpec`, `MarkSpec`, `TitleSpec`, `ProjectionSpec`, `ProjectionDefinition`,
`RangeSpecScheme`, `GroupKey`, `IdentityScale` and `SequentialColorScale`, plus
`SignalResolver.session`, `BinTransform.binSettings` and the `aggregateOver`, `groupKey` and
`groupTuples` functions. The exported Swift surface is 4,929 symbols.

### Changed

- **An extent that is not finite is no extent at all**, and `ExtentTransform.extentOf` is now public
  so that one function answers it. `Extent.js` ends
  `if (!Number.isFinite(min) || !Number.isFinite(max)) { warn; min = max = undefined; }`, and the
  infinity is not filtered on the way in — `Number.isFinite` is asked of the *result*, so one
  infinite value takes the whole extent with it and the scale over that column gets
  `[undefined, undefined]`, answers `NaN` for everything and draws no axis at all. A column of
  infinities, a column with no number anywhere in it and a column with no rows all reach the same
  place.

  The rule was transcribed twice and only the `extent` transform had it right; the scale resolver's
  copy filtered non-finite values out and then reported the extent of what was left. Sharing it
  means `ExtentTransform.extentOf` crosses to foreign hosts, which is **one new exported symbol**
  (`ExtentTransform.extentOf(values:)`, 4924 in total) and one new line in each of
  `vega-dataflow`'s two ABI dumps. Additive: nothing that compiled before stops compiling.

- **A discrete scale's domain holds values, not their text.** `BandScale.domain`,
  `PointScale.domain` and `OrdinalScale.domain` are `List<VegaValue>` where they were
  `List<String>`, and `BandScale.invert` and `invertRange` answer values for the same reason. It is
  a source-incompatible change to those five signatures, and it is what upstream's own shape is: d3
  builds a discrete scale's index on an `InternMap`, keyed by **value**, so `scale("1001")` finds
  nothing where `scale(1001)` finds a band, and `+null` is `0` where `+"null"` is `NaN` — a
  time-formatted axis reads `01 AM` for a null band and read `0NaN` here.

  Three rules come with it, each upstream's and none derivable from the others: a *data-driven*
  domain dedups by the group key `'' + value` and keeps the group's first raw value; a *literal*
  domain dedups through the `InternMap` by value, so `[1001, "1001"]` stays two entries; and a band
  scale answers **`undefined`** rather than a null for a value it does not hold. Two further
  transcriptions fell out: the guides now coerce with `Number(value)` rather than a looser reading,
  and a caption's long date form uses the locale's own `%X` instead of a second spelling of the
  American clock that had drifted to a padded hour — `1:00:01 AM` upstream against `01:00:01 AM`
  here, visible only before ten in the morning.

- **A schema sweep for Vega-Lite, comparing the Vega it compiles into.** The sister of the Vega
  property sweep, one layer up. That one sweeps what Vega declares and compares the *scene*; this
  sweeps what **Vega-Lite** declares and compares the **specification it emits**, because that is
  where a Vega-Lite defect lives. Vega-Lite's whole value is the defaults it supplies — a scale type,
  a stack transform, a tick count, a label angle, a band size — and every one of them is a property
  of the Vega it produces. Comparing the emitted specification names the rule that drifted; comparing
  the picture would say "some marks moved".

  The surface is much larger than Vega's: 458 definitions, a `MarkDef` of 88 properties, an
  `Encoding` of 38 channels, a `Config` of 72. The 283 fixtures cover what people draw; this covers
  what the schema says can be written. One family per **mark type**, twelve of them, sweeping the
  `MarkDef` table against a chart that suits the type — an arc gets a `theta`, a line an ordered `x`,
  a text something to write. **8484 specifications, every one of which upstream compiles.**

  `scripts/vega-lite-property-sweep.sh` runs it; `VegaLitePropertySweepTest` is the comparison, and
  it is **a measurement rather than a gate**, the same course the other sweeps took.

  It found **67 differences**, in five causes:

  * **`cornerRadiusEnd` on a mark that is not a bar** — 44 of the 67. Upstream emits nothing for it
    on an arc, an area, a circle or a point; this compiler writes `cornerRadiusTopLeft` and
    `cornerRadiusTopRight` onto all of them;
  * **`invalid`** — `break-paths-show` and `break-paths-filter` build a different data pipeline here:
    a filter that upstream does not add, a source a scale's domain names differently, and one data
    entry too many or too few;
  * **`outerRadius` on a text mark** — upstream emits a `radius` and this does not;
  * **`baseline` on a rect or a tick** — a `yc.band` missing from the emitted encoding;
  * **`align`, `size` and `orient`** on one mark type each.

  Recorded rather than fixed in this change: the sweep is a measurement, and each of those is its own
  defect with its own fix.

- **The sweep reads the configuration, and finds a family of defects.** Eighteen families more, one
  per configuration block plus one for the fourteen scalars at its top. A configuration is a
  *different code path* to the same properties: `getMarkConfig` walks the configuration chain and
  never looks at the mark definition, where `getMarkPropOrConfig` reads the definition first, and the
  two have already disagreed here over `invalid`. A property the mark families agree on may still be
  read wrongly out of a theme — which is exactly what this found. The axis block is swept three times
  over, plain and `axisX` and `axisBand`, because the same table resolved at three scopes is three
  answers and which one wins is the rule rather than the value.

  **21251 specifications, up from 9274**, every one of which upstream compiles.

  It found **156 differences**, all of them in the new families and none in the old. The largest
  group is one sentence: **a mark property written in a theme is not read.** A `size`, a
  `discreteBandSize`, a `radius`, an `outerRadius`, a `theta`, a `startAngle`, a `cornerRadiusEnd`,
  an `x` or a `y` on `config.bar`, `config.text`, `config.arc`, `config.tick` or `config.rect` leaves
  the mark at the default it would have taken with no theme at all — a bar keeps its bandwidth where
  upstream gives it the configured width, an arc keeps `min(width,height)/2` where upstream gives it
  the configured radius. The rest: `aria` and `ariaRoleDescription` from a theme, the four
  `gradient*Length` bounds and `unselectedOpacity` on `config.legend` passed through to the output
  instead of being read, `continuousPadding` and `bandPaddingOuter` on `config.scale`, `titleAngle`
  on `config.header`, `orient` on the axis blocks, `fieldTitle`, and `invalid` choosing a domain's
  source.

  Recorded rather than fixed in this change: the sweep is a measurement, and each cause is its own
  fix.

- **The sweep reads the encoding, and finds four causes.** Nineteen families more, one per
  **encoding channel**, sweeping the properties that channel's field definition declares — the same
  reasoning one level over from the mark: what a property means is the channel's question, and a
  `stack` belongs to a position where a `legend` belongs to a colour. Several channels appear twice
  under different measures, because the measure is most of what decides the answer: an `x` over a
  number and an `x` over a date are different charts, and a rule that reads one correctly can still
  read the other wrong. **9274 specifications, up from 8484**, every one of which upstream compiles.

  The generator now asks each family what to read rather than knowing: it had `MarkDef` written into
  its loop, which is why the encoding was never swept.

  It found **58 disagreements**, of which **34 are defects here** in two causes:

  * **a counting aggregate does not re-type its channel** — 32 of the 34, across eight families.
    `count`, `distinct`, `valid` and `missing` force the type to quantitative whatever the chart
    stated, and upstream says so out loud: *Invalid field type "nominal" for aggregate: "count",
    using "quantitative" instead*. Left nominal, the channel keeps a band or ordinal scale where
    upstream builds a linear one, and the axes, the legend and the mark's extent all follow it;
  * **`stack: "normalize"`** on a nominal `y` and on a temporal `x`, where upstream formats the
    axis `.0%` and this does not.

  Recorded rather than fixed in this change: the sweep is a measurement, and each of those is its own
  defect with its own fix.

  The other **24 are upstream's**, and the sweep now reports those apart rather than counting them
  against this compiler — a sweep that only counts differences invites the next reader to close them
  all, and these must not be closed. Both emit a specification that does not work:

  * a bucketed instant on a **polar** channel makes upstream read `…_offsetted_rect_start` and
    `…_offsetted_rect_end`, columns no formula in the same specification writes.
    `useRectOffsetField = fieldDef.timeUnit && bandPosition !== 0.5` is true when `bandPosition` is
    *undefined*, which it is for an arc since no `timeUnitBandPosition` is configured for one, while
    the formulas that would write those columns are guarded by
    `rectBandPosition !== undefined && !== 0.5`. The angle resolves to nothing and the arc is not
    drawn. 22 cases;
  * a **`bandPosition` outside `[0, 1]`** is written into a *signal* using bare column names —
    `scale("theta", 5 * v_start + -4 * v_end)` — because the `datum` guard is
    `0 < bandPosition && bandPosition < 1`. That is right at the two edges, where the name is a
    field reference, and wrong outside them, where it is a signal. `vega.parse` refuses the result
    outright: *Unrecognized signal name: "v_start"*. 2 cases.

  Both are **listed, not skipped**: still compared, and reported under their own heading with the
  reasoning, so the day upstream fixes one the case starts failing rather than sitting unnoticed in a
  skip list.

  One difference was the instrument's own and is fixed here rather than recorded. The facet families
  first gave `row` and `column` the same column that was already on `x`; upstream emits
  `groupby: ["c", "c"]` for that chart and this compiler emits `["c"]`, so all 30 cases in both
  families reported that one disagreement instead of the property each was there to try. The facet
  channels now take a different column. The disagreement itself is real and is written down here so
  that changing the chart does not lose it.

- **The sweep reads `config.range`, and agrees.** The six palettes a theme sets — `category`,
  `ordinal`, `heatmap`, `ramp`, `diverging`, `symbol` — read from `vega-parser`'s own default
  configuration, since the schema declares `config` as an object and says nothing about what goes in
  it. A chart that says `"range": "category"` is saying "whatever the theme thinks a category looks
  like", which is how every Vega-Lite chart gets its colours. Its own base chart, with one scale per
  name so each entry has something to land on. **7510 charts, up from 7499.**

  **No differences.** Recorded because a measurement that found nothing is still a measurement, and
  the families stay as a net: all three forms a range is written in — a scheme by name, the colours
  written out, and a scheme with an `extent` that reverses it — agree entry for entry.

  Each case was checked to *change the drawing* before the agreement was believed. Two did not at
  first: a diverging range given `extent: [0, 1]` draws what a plain one draws, because an override
  replaces the default entry rather than merging into it and the default's `[1, 0]` goes with it;
  and a cross, a diamond and a square all measure the same box, so a row of them says nothing about
  which was drawn. A case that cannot fail is not evidence.

- **The sweep reads the view itself, and both harvesters measure the surface with one function.**
  `width`, `height`, `padding`, `autosize` and `background`: the five properties a specification
  writes beside its marks, which decide how big the drawing is rather than what is in it. Every case
  the sweep compares already checks the surface, so this is the one family whose whole subject is the
  number every other family checks in passing. **7499 charts, up from 7482.**

  `autosize` and `padding` are each declared as *either* a word or an object, and the generic rules
  pick the word: sweeping only that leaves `contains` and `resize` unreached, and
  `contains: "padding"` moves every mark in the chart. Both forms are swept now.

  The first difference it reported was its own. `reference.js` and `property-sweep.js` each had a
  copy of `surfaceSize`, and only one of them knew that `autosize: none` takes the declared size
  verbatim and lets the content overflow — so the sweep measured the reference by one rule and this
  engine by another, and called the gap a defect. There is one definition now, in `normalize.js`,
  and both harvesters import it. **A measurement worth making twice is worth defining once.**

- **The sweep reads the mark config blocks, which reach every encode channel.** `config.rect.blend`
  and a rect's own `blend` are the same channel and a different piece of code. Eleven families — one
  per mark type, plus `config.mark` and `config.style.<name>` — each writing the channel table the
  matching `encode-<type>` family writes, into `config` rather than onto the mark. **7482 charts, up
  from 4733**, and 368 differences in 19 of the 57 channels a mark config can carry. Fixed below.

- **The sweep reads a group's `layout`, which is a subsystem no other family reaches.** Every other
  chart the sweep writes has one group or none, and every one of the ten layout properties is a
  relationship *between* cells: how they line up, how far apart they sit, whether a cell narrower
  than its column hugs the left of it or floats in the middle. So the family brings a trellis of its
  own — six cells of six widths and two heights in a grid of three, each with a title for
  `titleBand` to band and an axis for `bounds: "full"` to measure, because the differences between
  the cells are the only thing any of these properties can act on. **4733 charts, up from 4702.**

  Four differences, all real and all fixed in this release. Writing the base chart found a fifth
  thing worth knowing: a facet group's datum is its grouping key and nothing else, so a cell that
  reads `{"field": "w"}` off a facet grouped by `c` alone finds no width at all — which is how the
  `bounds: "flush"` case came to be measuring sizeless cells, and how the missing fallback surfaced.

- **The sweep reads the `config` block, which is the same property table reached by different code.**
  `config.axis.labelAngle` and an axis's own `labelAngle` are one property and two pieces of code:
  upstream reads every axis property through `lookup(spec, config)`, which answers
  `spec[p] ?? config[p]`, so a property this engine reads off the specification alone is honoured
  there and ignored here — silently, and for every chart that sets a theme rather than an axis. The
  schema has nothing to say about `config`: it declares it as `{"type": "object"}`, so the properties
  come from the guide's own table and the *route* is what is being swept. **4702 charts, up from
  4104.**

  A config family also reaches **both** axes where the `axis` family reaches only `axes[0]`, which is
  how the widening found a defect that has nothing to do with config at all. Three differences, all
  real, and all now fixed in this release: `tickOffset` applied only to a band axis, `position` read
  from the config, and the band correction sitting below `config.axis` instead of above it.

- **The sweep reads every projection, which nothing else here reaches by property.** A projection is
  the one part of a specification whose correctness is invisible until it is drawn: a formula, a
  clipping rule and a resampler, and the whole of it lands in a path string. The corpora cover the
  handful of maps people draw; `GeoProjectionTypesTest` pins each type's default constants against
  `d3-geo`'s own path strings. Neither reaches a *property* — a `clipAngle` on a stereographic, a
  `fit` on an `albersUsa`, a `precision` of zero.

  One family per registered type, seventeen of them, read from `vega-projection`'s own registry
  table rather than written down. Each draws the same small geography, chosen to be awkward: a
  polygon at the pole, one across the antimeridian that has to be cut in two and stitched to the
  seam, a line with no area and a bare point, which is drawn by `pointRadius` rather than by the
  projection at all. Two comparisons rather than one — `geoshape` for the path string, where the
  clipping and the resampling live, and `geopoint` for an x and a y, which is the formula with
  nothing to hide behind. **4127 charts, up from 2999.**

  Properties come from the schema *and* from `projectionProperties`, the nineteen names upstream
  forwards in code: `reflectX` and `reflectY` are missing from the schema, and so are the nine that
  belong to projection families `vega-projection` does not register. Their shape is read off a live
  projection rather than written here. Two mechanisms were needed and both are general: a family may
  now state values for a property whose schema declaration is a *container* rather than a value —
  `fit` is "an object or an array", and the array rule was offering a projection `[4, 2]` to fit
  itself to — and a family may now state that a property is **swept here** against a shared skip,
  which `scale` needed: it names a scale everywhere in a specification except on a projection, where
  it is the zoom, and the shared skip had quietly taken the most consequential number a map has.

  The widening found **68 differences in five causes**, all real:

  * the **identity** projection honours four things `d3-geo`'s does not have. Its identity is an
    affine transform — `transform(postclip(stream))`, with setters for `scale`, `translate`,
    `reflectX`, `reflectY` and `clipExtent` and nothing else — where this engine builds it out of
    the spherical projection with a flag, so a clip angle clips it to a circle, a centre and a
    rotation turn it, and the adaptive **resampler** runs on coordinates that are already on the
    page: a straight edge from `[-100, 20]` to `[-60, 20]` bulges by 1.7 pixels, because the
    midpoint it tests for is a great-circle midpoint. 63 of the 68;
  * `precision: 0` on a gnomonic or an orthographic projection resamples differently;
  * `scale: 0` on a mercator or a transverse mercator leaves this engine measuring `-Infinity` where
    upstream draws a two-unit shape;
  * `clipAngle: 0` on a stereographic projection clips to something different here;
  * a projection's **`angle`** is applied here and ignored upstream — found by reading rather than by
    the sweep, since the schema does not declare it. It is not in `projectionProperties`, so
    `vega-geo` never forwards it, and probed: an `angle` of 30 moves nothing upstream.

  Recorded rather than fixed in this change: the sweep is a measurement, and each of those is its own
  defect with its own fix.

- **A gradient legend over a scale that carries no colours is reported rather than matched.** This is
  a deliberate divergence, recorded with its evidence rather than left to be rediscovered.

  Upstream draws the legend. `scale_gradient` does not ask what kind of scale it has — it samples it
  and stores whatever comes back as the stop's colour, `stops.forEach(_ => gradient.stop(fraction(_), scale(_)))`
  — so a `size` scale ranged `[4, 361]` yields
  `{"gradient": "linear", "stops": [{"color": 4, "offset": 0}, {"color": 27.8, …}]}`: a gradient whose
  stops are **numbers**. Vega emits it and no renderer can paint it.

  Matching it would mean widening `GradientStop.color` from `SceneColor` to something that can hold a
  number, through every renderer that consumes it — the Android canvas, the SVG writer, and the Swift
  surface, where it is a published type and moves the foreign API snapshot. The return is a legend
  that still cannot be drawn. So this reports instead, which tells the reader what upstream leaves
  them to discover from a blank space.

  Reachable from Vega-Lite by `{"legend": {"type": "gradient"}}` on a size or shape channel, which is
  why it is a diagnostic rather than a silent skip. Found when the Vega-Lite compiler began honouring
  a stated legend type and its fixture could not draw the half it now emitted correctly.

- **The sweep reads a stated string.** `declaredValues` handled enums, booleans, numbers, colours and
  number arrays, and skipped every property whose schema says only "string" — 77 of them across the
  families, the largest omission the manifest recorded and a limitation of the generator rather than
  a decision about what is worth trying. **27513 specifications, up from 27251**, and the skip count
  falls from 782 to 520.

  One value each, chosen to be a value the property can actually take: a d3 specifier where a format
  is wanted, a Vega shape name where a symbol is, prose where nothing distinguishes one string from
  another. A nonsense string would still compile and still be compared, but it would compare a chart
  nobody could draw, and a difference found that way costs more to read than it is worth.


- **A legend told which kind to be, and one told its swatches' opacity.** `getLegendType` is
  `getFirstDefined(legend.type, defaultType(params))`, so a channel that states its legend's kind
  gets it — and every rule keyed off the kind follows: which properties survive the prefix filter,
  whether a `gradientLength` is written, which encode block is built. Read as the inferred kind
  alone, a stated one was ignored.

  A legend that is the kind it would have been anyway **does not say so**:
  `if (isColorChannel(channel) && isContinuousToContinuous(scaleType)) { if (legendType === 'gradient') return undefined; } else if (legendType === 'symbol') return undefined;`.
  Only the kind that had to be asked for is written; this wrote whatever the chart stated, so the
  redundant half came out too.

  And a legend naming a `symbolOpacity` has said all there is to say — it reaches the swatch through
  Vega's own legend handling, so upstream stops deriving one from the mark and writes nothing into
  the encode block. Derived anyway, the mark's opacity was written *over* the legend's: a chart
  asking for swatches at a tenth got them at the marks' seven tenths. The test is for **presence**,
  not truth, so a legend asking for zero suppresses the derived value too.

  `a-legend-told-which-kind-to-be` is new, five rows. Six mutants, all killed — but only after the
  fixture was rebuilt twice: a concatenation **shares its scales by default**, so four rows over four
  distinct fields still collapsed into two legends that tested none of them. It now resolves its
  scales independently, and says so.

  **The last 8 of the guide sweep's differences close with this: 27227 of 27251, and nothing
  differs.**


- **A scale property its channel does not understand is not honoured.** Two of them, each with its
  own test.

  A **scheme** is a colour channel's word:
  `case 'interpolate': case 'scheme': case 'domainMid': if (!isColorChannel(channel)) { return log.message.cannotUseScalePropertyWithNonColor(propName); }`,
  and `parseRangeForChannel` then falls through to the range the channel would have taken anyway. A
  position given `category10` is still `[0, width]`. Written through, Vega was handed a horizontal
  axis whose range was a palette, and the marks were placed at colours.

  **`rangeMin`/`rangeMax`** replace the ends of a range only where there are two ends to replace:
  `isArray(d) && d.length === 2`. A colour scale's default range is the word `"ramp"`, so the two
  properties do nothing there; filling the missing end with a zero turned it into a range between
  two numbers, which paints nothing. The length test is a length test and not a null check because
  of `strokeDash`, whose default range is an array of **five** dash patterns — no single end to
  replace, and upstream leaves all five alone.

  `a-scale-property-its-channel-understands` is new, four rows, two of which must not move: a
  `rangeMin` on a size, where the default range is a genuine pair and it does what it says, and the
  `strokeDash` case. Four mutants, all killed — the last only after the `strokeDash` row was added,
  which is what made the length test reachable at all.

  **23 of the guide sweep's differences close with this**; 27219 of 27251 agree.


- **A legend keeps only the words its own kind understands.** The test is the property name's
  **prefix**, not a list:
  `if ((legendType === 'gradient' && property.startsWith('symbol')) || (legendType === 'symbol' && property.startsWith('gradient'))) { continue; }`.
  A ramp has no symbols to colour and a row of swatches has no ramp, so the settings of the other
  kind are dropped where they are *read* rather than ignored where they are drawn. Written through,
  as this compiler wrote them, Vega is handed a legend carrying instructions for the kind it is not.

  `a-legend-keeps-its-own-kinds-words` is new: a gradient legend and a symbol legend given the same
  six properties, so each row carries its own must-not-change half. `titleColor` and `labelColor`
  survive on both, because the rule is a prefix test and a property that merely *contains* the other
  kind's name is untouched. Five mutants, all killed, including the whole-name test in place of the
  prefix.

  **444 of the guide sweep's 516 differences close with this** — one rule, appearing once per CSS
  colour name the schema declares, times three properties. 27196 of 27251 agree.

- **The sweep reads a channel's own guides.** Eight families more, one per (guide, channel) pair —
  `{"encoding": {"x": {"axis": {…}}}}` and its kin — over the four tables the encoding families had
  been skipping with "a family of its own to write": `Axis` at 78 properties, `Legend` at 66,
  `Header` at 32, `Scale` at 24.

  A channel's own block is a **different code path** from a theme's, which is why both are swept: the
  stated one is explicit where the configured one is derived, and upstream resolves them with
  different functions. **27251 specifications, up from 21251**, every one of which upstream compiles.

  All three `guide-axis-*` families came back clean, which is a result rather than an absence: a
  channel's own axis block was already faithful.


- **An assembled axis writes everything the chart stated, then everything derived.** Two rules
  compose to give that order. `parseAxis` fills the component by walking `AXIS_COMPONENT_PROPERTIES`
  rather than in whatever order its rules fire, and `Split.combine` puts the halves in a stated
  order with a comment saying so: `{...this.explicit, // Explicit properties comes first
  ...this.implicit}`.

  This compiler walked its own insertion order, which agrees wherever the two coincide and not
  otherwise. The clearest case is an axis stating a `labelAngle`: the angle was written before the
  `labelAlign` it *derives*, where upstream writes every stated property first and the derived
  alignment later, among the implicit ones.

  The document's own `aria: false` moves with it. Upstream spreads it after `...axis`, which in
  JavaScript overwrites an existing key **in place** and appends only a new one — and its component
  already carries an `aria`, so the value lands at the property's own position rather than at the
  end. It is now written into the component for the same reason, still overruling an axis that
  states `aria: true`.

  **No gate here can see any of this**: `SpecDiff` ignores object key order by design.
  `AxisKeyOrderTest` is new and holds it, with upstream's own output for the same chart pasted whole
  rather than summarised. Three order-only mutants are killed by it while the fixture gate stays
  green, which is what says it earns its place.


- **An assembled scale writes its keys in upstream's order.** `assembleScalesForModel` builds the
  object from a literal rather than by accumulating into one, so the order is stated rather than
  incidental: `{name, type, ...domain, ...domainRaw, range, ...reverse, ...otherScaleProps}`.
  `domainRaw` and `reverse` are the two this compiler left to fall in wherever they happened to be
  set — a selection's raw domain arriving after the range, a reverse anywhere at all.

  **No gate here can see it.** `SpecDiff` ignores object key order, by design and for good reason:
  two specifications differing only in key order are the same specification to Vega, and to every
  reader that is not a human diffing bytes. So the fixtures, the scene comparison and the
  21251-case sweep all agree either way. `ScaleKeyOrderTest` is new and holds it instead, on the
  precedent of `JavaScriptKeyOrderTest` and `RoundedStackGroupOrderTest`.

  Both order-only mutants — `reverse` before `range`, `domainRaw` after it — are killed by that test
  while the fixture gate stays green, which is the demonstration that it earns its place.


- **`config.view` is one of the mark blocks, and an object-valued `config.mark.tooltip` is spent
  rather than passed on.** Two things a configuration must not hand Vega.

  `MARK_STYLES = new Set(['view', ...PRIMITIVE_MARKS])`, and the loop over it deletes the generic
  `VL_ONLY_MARK_CONFIG_PROPERTIES` from every member *and then* whatever that member has in the
  mark-specific table — where `view`'s entry is its five sizes. This compiler dropped the sizes and
  kept the rest, so `config.view.invalid`, a word Vega has never heard, was renamed into the `cell`
  style and shipped. The two lists are now applied to `view` by the same rule as to `bar` and `rect`,
  which is what upstream's single loop does.

  `if (config.mark.tooltip && isObject(config.mark.tooltip)) delete config.mark.tooltip`: a tooltip
  written as an object says *which* fields to show, a question only Vega-Lite can answer, and it is
  spent while compiling into the `tooltip` channel on the marks. A bare `true` is Vega's own switch
  and travels through untouched.

  `a-config-block-that-keeps-only-vegas` and `a-config-tooltip-vega-understands` are new — two charts
  because a configuration is chart-level and the two tooltip forms contradict. Four mutants, all
  killed, including the one that drops *every* tooltip rather than only the object form.


- **A guide's default caption comes from one of three formatters, and `config.fieldTitle` picks
  which.** `defaultTitleFormatter` switches on it — `plain` is the bare field, `functional` spells
  the derivation as a call, and everything else is the verbal one. Only the verbal one was
  implemented here, so a theme asking for either of the others was answered with prose it had not
  asked for: `Mean of v` where the chart wanted `v` or `MEAN(v)`.

  The key itself reaches the emitted configuration either way — Vega has no use for it and upstream
  passes it through regardless — which is why a sweep over what is *emitted* could not see this, and
  why it was recorded as debt when the key's pass-through was fixed.

  Two edges are upstream's own and are reproduced rather than tidied. A **count** has no field, so
  `functional` writes the literal `COUNT(undefined)` — JavaScript's stringification of an absent
  value, where Kotlin's would be `null`. And under `plain` that same count has no title at all, so
  its field is announced in the spoken description under an **empty name**: `": " + format(…)`,
  the number read out with no label. That branch was unreachable until `plain` began to be honoured.

  `a-field-title-spelled-plain` and `a-field-title-spelled-functional` are new, five panels each —
  a mean, a bucketed month, a bin, an argmax and a count. Seven mutants, all killed.


- **A legend's swatches are painted the way the marks they stand for are painted, and a style block
  is part of that.** `symbols` in `legend/encode.ts` opens with
  `applyMarkConfig({}, model, FILL_STROKE_CONFIG)`, which asks `getMarkConfig` for each of the nine
  stroke and fill properties — and `getMarkConfig` reads a **style block first**, then
  `config[marktype]`, then `config.mark`. This compiler asked the flattened table of the last two,
  which has no styles in it at all.

  So a chart whose marks name a style that outlines them left its swatches unoutlined; and where the
  style was the only thing painting them, the legend came out with **no `encode` block whatsoever**
  rather than with the wrong one — which is how it was found, by two separate changes whose fixtures
  tripped over it and which both stopped rather than reaching into this file.

  `a-legend-symbol-wears-the-marks-stroke` and `a-legend-symbol-wears-a-styles-stroke` are new. They
  are two charts rather than two rows of one because **two size legends over the same field are
  hoisted into a single legend**: the first draft put them side by side, and the second row's style
  never reached a legend at all. Both mutants — the flattened table, and an expression written as a
  value rather than passed through `signalOrValueRef` — are killed only once they are apart.


- **An axis is drawn on the side the theme asked for, and a trellis heading faces the way it was
  turned.** Four rules, all of them a guide reading something a theme wrote and none of them read
  before. The side an axis is on is settled from three places rather than one — `const orient =
  axis?.orient || config[channel === 'x' ? 'axisX' : 'axisY']?.orient || config.axis?.orient ||
  defaultOrient(channel);` — and this compiler asked only the first, so a document that puts every
  vertical scale on the right of every chart was answered with Vega-Lite's own default. The side
  matters twice over: it is written onto the axis, `orient` being one of
  `propsToAlwaysIncludeConfig` because Vega has no `config.axis.orient` to apply it from, and it is
  what every label is turned to face, `defaultLabelAlign` and `defaultLabelBaseline` flipping their
  answer where an axis has been moved off its main orientation. A block named after a *kind of
  scale* is a third case again: `config.axisBand.orient` wins the side, `getAxisConfig` asking
  `vlOnlyAxisConfig` before `vgAxisConfig`, while the labels stay turned for the side the chain
  above resolved — upstream's own two-tier reading, reproduced rather than repaired. The chain is
  `||` and not `??`, so an axis writing `"orient": null` steps past its own falsy word into the
  theme's side.

  Beside it, the one axis property a theme is never asked about: `isAxisProperty(property) &&
  property !== 'values'` excludes it by name, because the ticks an axis shows are values of its own
  column and a list written once in `config.axisQuantitative` would be forced onto every measured
  axis in the document. This compiler wrote it out from every Vega-Lite-only block.

  `config.aria: false` takes a whole drawing out of the accessibility tree, and each guide has to
  carry that on itself — `...(config.aria === false ? {aria: false} : {})`, spread *after* the
  axis's own properties, so it overrules an `"aria": true` the axis states. Nothing was written, so
  every axis in such a document announced itself to a screen reader.

  And the heading over a trellis faces the way its captions do, by the same two rules:
  `assembleTitleGroup` spreads `defaultHeaderGuideBaseline(titleAngle, headerChannel)` and
  `defaultHeaderGuideAlign(headerChannel, titleAngle, titleAnchor)` into the title it builds,
  exactly as `assembleLabelTitle` does off `labelAngle` and `labelAnchor`. Neither was called for a
  heading, so a trellis that turned its heading drew it turned and still anchored as though it were
  flat, and one that anchored its heading to one end of the grid drew it centred — as did every
  trellis in a document whose theme wrote `config.header.titleAngle` once. The anchor is read before
  the angle, so an unturned heading is still pushed to its end; the angle is normalised for a
  heading and not for a caption, which is upstream's asymmetry and decides which arm of each rule a
  negative turn lands in. The anchor is also the whole of `layout.titleBand` —
  `LAYOUT_TITLE_BAND = {column: {start: 0, end: 1}, row: {start: 1, end: 0}}`, the two bands
  numbered from opposite corners — which was not emitted at all, for a crossed grid or a wrapped
  one.

  The Vega-Lite schema sweep drops from 30 differing cases to 12.
- **A stack whose rounded end came from a theme is rounded once, not segment by segment.**
  `parseMarkGroups` decides whether a bar is drawn inside a group of its own from
  `const hasCornerRadius = VG_CORNERRADIUS_CHANNELS.some((prop) => getMarkPropOrConfig(prop, model.markDef, model.config))`,
  and then `if (model.stack && !model.fieldDef('size') && hasCornerRadius)`. Which mark definition is
  being asked is the whole of it: `initMarkdef` has already run, and it is what turns
  `cornerRadiusEnd` — a word those five Vega channels do not include — into two of them, by way of
  `for (const newProp of newProps) { markDef[newProp] = cornerRadiusEnd }`. This asked the mark as it
  had been *written* rather than as it had been rewritten, so it saw a radius only when the chart put
  one on the mark itself. A theme that rounds every bar in a report — `config.bar.cornerRadiusEnd`,
  whose point is that no chart has to mention it, and equally `config.mark` or a style block — opened
  no group at all, and each segment of each stack was rounded separately, joins and all, where
  upstream rounds the stack once at its two ends.

  `markDef[newProp] = cornerRadiusEnd` is an assignment and not a default, and was applied here as
  one: the rewrite ran first and the mark's own properties were written over the top, so a bar asking
  for a rounded end *and* a square top-left was drawn with the square. Upstream draws the rounded
  end, and only the corners that word does not claim survive.

  Two things inside the grouping were wrong underneath. The group's radii and its stroke are looked
  up with `getMarkConfig(key, model.markDef, model.config)`, which consults the **style blocks
  first**; this read a single flattened table of `config.mark` and `config.bar`, which has no style
  blocks in it, so a style that rounded and outlined a bar left the group with neither — and left the
  segments holding a radius they were supposed to have surrendered. And the two branches of
  `getGroupsForStackedBarWithCornerRadius` are not mirror images: only the horizontal one names the
  corner channels in its `pick`, so a stack lying on its side writes them before its extent and its
  clip rather than after. Neither the fixture gate nor the sweep can see that last one, object key
  order being ignored by both on purpose, so it is pinned by a test of its own.
- **Sixteen keys of a theme reached the wrong side of the compiler, and an emptied block reached
  Vega at all.** What survives `stripAndRedirectConfig` is decided by a list upstream wrote out by
  hand, `VL_ONLY_CONFIG_PROPERTIES`, and by a sweep at the end of it that asks about every property
  rather than about a named few. This compiler derived the list from the idea behind it — whatever
  only Vega-Lite understands is struck out — and the idea gives the wrong answer in both
  directions.

  Five keys are Vega-Lite's own and are nevertheless handed to Vega, which has no use for them.
  `fieldTitle` names the formatter a guide's default title is written by, `switch (config.fieldTitle)
  { case 'plain': return fieldDef.field; }` in `channeldef.ts`, and it is not on the list; neither is
  `timeFormatType`; neither are `headerRow`, `headerColumn` and `headerFacet`, though the `header`
  block beside them is struck out. Dropped here, a theme arrived at the renderer without them.
  Eleven go the other way and are struck out although Vega-Lite alone appears to read them: the ten
  per-direction type-based axis blocks, `axisXBand` and its kin — while `axisBand`, which this
  compiler resolves through exactly the same chain, is *not* on the list and stays. Passed through,
  each was a word Vega has never heard of in the configuration it applies to every axis.

  The closing sweep is the part that is not about a particular key: `for (const prop in config) { if
  (isObject(config[prop]) && isEmpty(config[prop])) delete config[prop]; }`. A block may arrive empty
  because the specification wrote it so, `{"config": {"axis": {}}}`, or because everything in it was
  Vega-Lite's own and has just been taken out, which is how `{"config": {"legend":
  {"unselectedOpacity": 0.3}}}` ends. Every block this compiler knew by name dropped its own, so the
  ones it passes through untouched — an axis, a projection, a range, a header, an empty parameter
  list — reached Vega as empty objects nobody had asked for, in a configuration upstream does not
  emit at all.

  The sweep goes no deeper than the configuration's own properties, which is the other half of the
  rule: `config.style` is what it asks about, not `config.style.named`. A named style written empty
  is therefore emitted exactly as written, where this dropped it and a theme that declares its styles
  up front and fills some of them in later arrived one style short.

- **A scale flag a theme asked for: a clamp, a rounding, an axis turned round.**
  `parseUnitScaleProperty` walks every scale property by name and, for each one the specification
  did not state, asks `const value = util.hasProperty(scaleRules, property) ? scaleRules[property]
  ({…}) : config.scale[property];` — eight properties work themselves out and every other one is
  whatever the theme named. That `else` arm was missing entirely, so `config.scale.clamp` and
  `config.scale.round`, the two flags `ScaleConfig` declares and no rule claims, did nothing at all:
  a theme could not clamp its continuous scales, and could not ask a whole document for
  pixel-aligned positions. Neither has a default, which is why the omission stayed invisible until
  somebody wrote one. It is written as the general rule rather than as two reads, because that is
  what it is — the arm takes whatever the theme names that the rules leave alone, so
  `config.scale.base` reaches a log scale and `config.scale.align` a band through it — and which
  scales each value reaches is the ordinary `scaleTypeSupportProperty` gate applied to a themed
  value exactly as to a stated one: a `clamp` needs a continuous scale to be the ends of, a `round`
  also suits a band or a point, and an ordinal colour scale takes neither. A property that *has* a
  rule never consults the theme here even where its rule answers nothing, which is what keeps
  `config.scale.zero: false` from reaching a bar's measure axis.

  `config.scale.xReverse` is the other half, and it is the entry a document written right to left
  sets once to turn every `x` scale round. It heads the chain that settles `reverse`: `if (channel
  === 'x' && scaleConfig.xReverse !== undefined) { if (hasContinuousDomain(scaleType) && sort ===
  'descending') { if (isSignalRef(scaleConfig.xReverse)) { return {signal:
  `!${scaleConfig.xReverse.signal}`}; } else { return !scaleConfig.xReverse; } } return
  scaleConfig.xReverse; }`. Only the tail of that was here — the part that reverses a continuous
  range because Vega cannot sort a continuous domain and a `sort: "descending"` has to be honoured
  some other way — so the theme's entry was never read and such a document came out left to right,
  every chart of it. It reaches every type of `x` scale, a band of categories included, since
  `scaleTypeSupportProperty` answers `true` for `reverse` whatever the scale is. The descending case
  **inverts** it rather than losing to it, which is what keeps a descending axis descending in a
  document read the other way, and an `xReverse` written as an expression is negated as an
  expression rather than dropped. The flag reaches past the scale as well: `getBinSpacing` multiplies
  the half-spacing that pulls each bucket's edge inward by `(reverse ? -1 : 1)`, so a histogram's
  rects move with the range.

  `a-scale-flag-a-theme-asked-for`, `a-scale-flag-an-x-axis-turned-round` and
  `a-scale-flag-an-x-axis-turned-round-by-an-expression` are new, three because the themes they need
  contradict each other. Between them: a band taking `round` and `align` and neither `clamp` nor
  `base`, a linear measure taking `round` and `clamp`, a log scale whose stated `clamp: false`
  outranks the theme while its `base` comes from it, an ordinal colour scale that takes none of the
  four, a quantitative colour scale that takes both flags, a band of categories turned round by
  `xReverse` while the `xOffset` scale beside it is not, a `y` that reverses from its own sort while
  the `x` reverses from the theme, a continuous `x` sorted descending where the theme's `true` comes
  out as `false`, a stated `reverse: true` that survives that, a binned rect whose spacing changes
  sign, and the same chain again with the flag written as a parameter. Seven mutants, all killed.

  6 of the configuration sweep's differences close with this; 21203 of 21251 agree.
- **A gradient legend is as long as the theme asked for, and a style block reaches Vega whole.**
  `stripAndRedirectConfig` deletes five words from `config.legend` on the way out —
  `if (config.legend) { for (const prop of VL_ONLY_LEGEND_CONFIG) delete config.legend[prop]; }`,
  where `VL_ONLY_LEGEND_CONFIG` is the four `gradient*Length` bounds and `unselectedOpacity`. They
  are Vega-Lite's own vocabulary, spent before anything is emitted: `defaultGradientLength`
  destructures the bounds out of the legend configuration and returns
  `gradientLengthSignal(model, 'height', gradientVerticalMinLength, gradientVerticalMaxLength)` for
  a vertical colour ramp, the same against `'width'` for a horizontal one oriented top or bottom,
  and the bare `gradientHorizontalMinLength` for a horizontal ramp anywhere else. Passed straight
  through, they reached the renderer as five words Vega has never heard of in the block it applies
  to every legend — and the length they were meant to decide was decided by a constant instead, so
  a theme that asked for a shorter ramp was answered with upstream's default hundred.

  The same function is where a `config.style` block was being filtered as though it were a mark
  config. It is not one: the Vega-Lite-only mark properties are deleted from `config.mark` and from
  each `config[markType]`, and from nowhere else, and the redirection that follows only merges a
  mark-type block *into* a style, `{...propConfig, ...config.style[toProp ?? prop]}`. A named style
  therefore keeps `color`, `invalid` and the rest, where this dropped them and a theme that styled
  one arrived at the renderer without them.

  Sizing a legend's rows was wrong underneath both. `legendEntryLayout` runs for every symbol
  legend — `entries.forEach(g => { g.width = widths[g.column]; g.height = g.bounds.y2 - g.y; })`,
  the widths being each column's maximum — where this sized a row only when a `clipHeight` asked
  for one. Invisible until something reads a row's rectangle: a legend a selection is bound to
  paints its rows transparent so a click anywhere along one is caught, and a row of no size catches
  nothing.
- **A scale's padding is read from the theme too, and an offset scale from its own two entries.**
  Upstream settles the whole `padding` before either half of it, and the first thing it asks is the
  configuration: `if (isContinuousToContinuous(scaleType)) { if (scaleConfig.continuousPadding !==
  undefined) { return scaleConfig.continuousPadding; } … return barConfig.continuousBandSize; } if
  (scaleType === ScaleType.POINT) { return scaleConfig.pointPadding; }`. Then the outer half of a
  band, the same shape: `if (scaleType === ScaleType.BAND) { return getFirstDefined(bandPaddingOuter,
  paddingInnerValue / 2); }`. This compiler began each of those chains one link late. It went
  straight to `config.bar.continuousBandSize`, so `config.scale.continuousPadding` did nothing at
  all — a theme could not pad a continuous position scale, and could not narrow a histogram's bars
  by the one entry written for that; and it always halved the inner padding, so
  `config.scale.bandPaddingOuter` did nothing either and a theme asking for wider ends got the
  built-in number. Note how far `continuousPadding` reaches: every continuous position scale on
  either axis, a plain line's `x` included, not only a bar's.

  The offset scales were a second arm of the same two rules, and this had neither:
  `} else if (isXorYOffset(channel)) { if (scaleType === ScaleType.BAND) { return
  scaleConfig.offsetBandPaddingInner; } }`, and for the outer `if (scaleType === ScaleType.POINT) {
  return 0.5; } else if (scaleType === ScaleType.BAND) { return scaleConfig.offsetBandPaddingOuter;
  }`. `offsetBandPaddingInner` and `offsetBandPaddingOuter` were never read, and since neither has a
  default the omission was invisible until a theme wrote one. The point case read `pointPadding`,
  which agreed only by the accident that its default is the same `0.5` — but that number is a
  constant with a reason of its own, the half step that puts an offset point on the centre of the
  band a bar would have filled, so a theme narrowing every other point scale used to pull those
  points off their bands.

  `a-scale-padding-a-theme-asked-for` is new: a band whose ends a theme widens, the same band with a
  stated `padding` that outranks it, a point scale `continuousPadding` never reaches, a plain line
  that it does, a bar where it outranks `config.bar.continuousBandSize`, and a stated `paddingOuter`
  over the theme's. `a-scale-padding-an-offset-scale-asked-for` is the second, because a conflicting
  theme needs a second chart: a grouped bar taking the configured offset paddings, offset points
  keeping the constant `0.5` against a theme that says `0.2`, and a plain point scale where that
  `0.2` does apply. Five mutants, all killed. **8 of the configuration sweep's differences close with
  this**; 21137 of 21251 agree. 300 Vega-Lite fixtures.
- **A mark property a theme asked for: `aria`, a role description, a rounded end, an aliased size.**
  Four more of the places upstream calls `getMarkPropOrConfig` read the mark definition and nothing
  else here, so a theme that spoke about them was not heard. `aria()` opens
  `const enableAria = getMarkPropOrConfig('aria', markDef, config)` and returns `{}` when it is
  false, so `config.point.aria: false` silences the encode block exactly as the mark's own does —
  and this compiler, asking only the definition, went on writing a role description for a mark
  upstream had already taken out of the accessibility tree. It also writes the switch *back*:
  `...(enableAria ? {aria: enableAria} : {})`, a bare `true` rather than a value ref, since it is
  Vega's own flag and not a graphic property. Nothing here wrote it at all. `getMarkGroup` asks the
  same question for the mark itself — `...(aria === false ? {aria} : {})` — and `initMarkDef` asks
  it for `cornerRadiusEnd` before resolving that into two of Vega's four corners, so a house style
  that rounds the top of every bar rounded none of them.

  The fourth is the tail all of them end in. `getMarkConfig` walks the style blocks under
  Vega-Lite's name for a property, then `config[marktype]` under Vega's name and then under
  Vega-Lite's, and only then `config.mark` under Vega's:

  ```js
  getFirstDefined(cfg, cfg, config[mark.type][vgChannel], config[mark.type][channel],
                  vgChannel ? config.mark[vgChannel] : config.mark[channel]);
  ```

  This compiler had one lookup of the five — `config[marktype]` under Vega's name — which is enough
  for a property Vega and Vega-Lite spell alike and nothing at all for the aliased pairs. A text
  mark's `size` is Vega's `fontSize` and a path mark's is its `strokeWidth`, so `config.text.size`
  sized no label and `config.line.size` thickened no line: the arm that would have answered was the
  one under Vega-Lite's own name, never asked. A `cornerRadiusEnd` bound to a parameter was written
  out as a value besides, where `markDefProperties` passes it through `signalOrValueRef` — a bar
  tied to a slider was drawn with an object for a corner.

  `a-mark-property-a-theme-asked-for` is new: a bar the theme rounds and names, one stating its own
  radius and name over the theme's, a point the theme takes out of the tree, a text mark sized by
  the theme and one stating its own, a line the theme thickens, and a bar whose radius is a
  parameter. Seven mutants, all killed. **25 of the configuration sweep's differences close with
  this**; 21154 of 21251 agree. 299 Vega-Lite fixtures.

  What the theme's `cornerRadiusEnd` uncovers behind it is *not* fixed here, and it is why the
  `config-bar-cornerRadiusEnd` cases still differ: a **stacked** bar with any corner radius is
  wrapped in two groups upstream, `getGroupsForStackedBarWithCornerRadius` moving the radius and the
  stroke onto the outer one so that the stack is rounded as a whole rather than each segment of it.
  That path is unimplemented here and always was; until now nothing reached it from a theme, so the
  sweep reported the missing corners instead of the missing groups. It is its own defect with its
  own fix.
- **What a mark does with a value it cannot place is read from the whole configuration chain.**
  `assembleDomain` and the mark's own `defined` both ask `getMarkConfig('invalid', markDef, config)`,
  which is
  `getFirstDefined(styleConfig, styleConfig, config[mark.type].invalid, config.mark.invalid)`. This
  compiler read `config.mark.invalid` and nothing else, so a theme saying `config.line.invalid` — or
  saying it in a style block — was dropped: the chart kept the default for its kind, `filter` for a
  point and `break-paths-show-domains` for a line, and the data pipeline then built the wrong number
  of datasets for it.

  `an-invalid-a-theme-asked-for` is new, with the mark's own value over a theme's to keep that order
  drawn. Four mutants, all killed. **15 of the configuration sweep's differences close with this**;
  21144 of 21251 agree.

  The **style** arm of that chain is resolved but not drawn, and the fixture says why: a style block
  written in a configuration is currently stripped from the emitted Vega where upstream passes it
  through, so a fixture using one would fail on that instead of on this.

- **A mark's default position is read from the whole chain too, and a second position reads its own
  channel.** `pointPositionDefaultRef` asks
  `getMarkPropOrConfig(channel, markDef, config, {vgChannel})`, which walks the definition under
  Vega's name for the channel and then Vega-Lite's, and then the configuration the same way. Read as
  the definition alone, a theme that places every arc at a `radius` or every label at a `theta`
  placed nothing: the mark fell through to the default it would have taken untouched — an arc to
  `min(width,height)/2`, a text to no angle at all.

  The second position was worse, and the theme is what exposed it. Upstream's fallback names the
  **second** channel throughout — `position2orSize(channel, markDef) || … ||
  {[vgChannel]: pointPositionDefaultRef({model, defaultPos, channel, …})()}`, with `channel` the
  second one — where this handed it the first. So everything that answered for a radius answered for
  the hole in the middle of it as well, and a themed pie came out a ring with nothing in it. The
  mark's own `radius` had leaked the same way for as long as that line existed; it took a theme to
  make it visible, because a chart that states a radius usually states its hole too.

  `a-position-a-theme-asked-for` is new: an arc whose radius a theme sets, a text whose angle and
  radius it sets, and a mark stating its own radius over the theme's to keep that order drawn rather
  than assumed. Three mutants, all killed. **38 of the configuration sweep's differences close with
  this**; 21129 of 21251 agree. 298 Vega-Lite fixtures.

- **A mark's size is read from the whole chain, not from the definition alone.** `getBandSize` asks
  `getMarkPropOrConfig(useVlSizeChannel ? 'size' : sizeChannel, mark, config, {vgChannel: sizeChannel})`,
  and that walks the definition under Vega's name for the property, then Vega-Lite's, then the style
  blocks, then `config[marktype]` under each name in turn, then `config.mark`. This compiler read the
  definition plus `config[marktype][width]` and stopped, so a theme that said `config.bar.size` was
  ignored and the bar kept the bandwidth it would have had with no theme at all.

  Three rules travel with it, each its own line in upstream and each missing here:

  * a configured `discreteBandSize` is taken **before** the band is measured —
    `config[mark.type]?.discreteBandSize || {band: 1}` — so the number wins and only its absence
    falls through to the whole band. Asked after the bandwidth, as it was, a theme's band size could
    never be reached on the scales it is written for;
  * a band size that is a *number of pixels* **centres** the mark, where only a fraction of the band
    leaves it at the leading edge. `defaultBandAlign` tests `isRelativeBandSize(bandSize)`, which
    this read as "a size channel was stated" — so a themed bar sat half its width to the left;
  * `minBandSize` is tested for **truth**, so a theme setting it to zero is asking for no floor
    rather than a floor of nothing, and the bandwidth is written alone.

  `getMarkPropOrConfig` and `getMarkConfig` are now two functions here rather than an inlined
  approximation of them, which is what the rest of the configuration families will need.

  `a-size-a-theme-asked-for` and `a-size-a-style-asked-for` are new; the second holds the two ends of
  the chain the first cannot reach, a size found early stopping the walk. Six mutants, all killed —
  including the one that puts the style block after the mark type's, which upstream puts first.
  **20 of the configuration sweep's 156 differences close with this**; 21091 of 21251 agree.
  297 Vega-Lite fixtures.

- **The oracle harvests captions from an SVG it had already flattened.** `canonicalSvg` replaced
  every run of whitespace with a single space so the written artefact would diff cleanly — and the
  guide captions and mark descriptions are read back out of *that* file, from the very attributes it
  had rewritten. Upstream's caption for an axis whose labels all format to nothing is
  `values from  to `, two spaces around a value that came out empty: `domainCaption` interpolates
  `values from ${fmt(d[0])} to ${fmt(peek(d))}` and neither end formats. The reference recorded one
  space, and the comparison then failed against an engine that had it right.

  Now only runs containing a **line break** collapse — that is the indentation the rule was for — and
  a run of plain spaces is content and survives. No other fixture's caption or description moves,
  which is the measure of how narrow the rule had to be.

  **Two entries that were going to be written as defects are withdrawn by this.** An axis whose
  labels are empty was said to be captioned differently here; it is not. Axes sharing a side, and a
  left beside a right, were said to be *ordered* differently here; they are not — that reading came
  from the same flattened reference, and five axes over three sides now agree exactly.
  `axis-time-format-oddities` goes back to stating its four cases as axes, two of them sharing the
  bottom, rather than working around a defect that was never in the engine.

  A gate that reports a fault the code does not have is the worst shape a reference can take: it
  costs more than a missing test, because it sends the next person to fix something that is already
  right.

- **A stack groups by the dimensions it was given and then by the facet's, concatenated rather than
  merged.** `groupby: [...this.getGroupbyFields(), ...facetby]`. A chart that facets by the column it
  also plots along names that column twice, and upstream writes it twice; this compiler filtered the
  second out.

  Grouping by `c` and then by `c` again is the same partition either way, so this is a difference in
  what is *emitted* rather than in what is drawn — which is the kind the specification comparison
  exists to catch and a picture cannot. The same rule was already written a few lines below for the
  imputation's own groupby, and applied to only one of the two.

  `a-stack-groups-by-what-it-was-given` is new, with the ordinary case beside it — faceting by a
  different column, where the two lists have nothing in common and concatenating and merging agree.
  Three mutants, all killed. 295 Vega-Lite fixtures.

  Found by the encoding sweep's facet families, which had been reporting this one disagreement for
  all 30 of their cases instead of the property each was there to try.

- **A gradient legend over a constant column shows the whole ramp, not the one colour.** A domain
  with no span is the one place upstream throws the domain away rather than consulting it:

  ```js
  if (!(max - min)) {
    // expand scale if domain has zero span, fix #1479
    scale = (scale.interpolator ? get('sequential')().interpolator(scale.interpolator())
                                : get('linear')().interpolate(scale.interpolate()).range(scale.range())
            ).domain([min = 0, max = 1]);
  }
  ```

  so the ramp is sampled end to end over `[0, 1]` — `ticks(15)` there being twenty-one values — and
  the single label sits beside its **middle**, which is what d3's `normalize` answers for coinciding
  ends: `constant(0.5)`.

  Unexpanded, the ticks between two ends that coincide are one value, so the legend collapsed to a
  single stop: a block of colour where the scale should be, with its label adrift at the start. The
  class had both readings in it — `position` already answered the middle and cited that rule, while
  `fraction` answered 0 — and only the first was upstream's.

  The replacement carries the scheme's **extent slice** and its interpolation space, because upstream
  copies the scale's resolved `range()` and an extent is already resolved into it; it does not carry
  a `log` or `pow` transform, there being no span left for one to bend.

  `legend-gradient-constant-domain` is new: the constant scale, the same scale with a span to say
  that only the degenerate case moves, and a constant one taking a slice of `viridis`. Four mutants,
  all killed. 216 Vega differential fixtures.

  Found by a Vega-Lite fixture — a `distinct` aggregate grouped so finely that every group held one
  row — whose compiled specification already matched upstream exactly.

- **A percent consumes what follows it, and a percent with nothing after it consumes itself.** d3
  reads the character after the percent — and a pad modifier before it — looks the character up, and
  pushes whatever the table gave back: the character itself where there is no entry, and the empty
  string where the pattern ended first, `charAt` past the end being `""`. This engine wrote the
  percent out instead, which is the one shape upstream never produces:

  | specifier | d3 | before |
  | --- | --- | --- |
  | `%b%` | `Jan` | `Jan%` |
  | `%~` | `~` | `%~` |
  | `%-~` | `~` | `%-~` |
  | `%-` | *(empty)* | `-` |

  One rule with four faces, and the last of them is why the pad modifier is now looked for *up to*
  the last character rather than one short of it: `%-` is a percent, a modifier, and then the end.

  It surfaces wherever a **number** specifier reaches a time scale — a normalized stack on a temporal
  axis is asked for `.0%` — and there the whole label differed by its final character.

  `axis-time-format-oddities` is new and holds all four, two as axes and two as text marks. The two
  are text because an axis whose every label is empty is described in a caption that differs here by
  a space, and axes sharing a side are listed in a different order than upstream — both real, both
  questions about guides rather than about this, and neither worth hiding this rule behind. 215 Vega
  differential fixtures.

- **A normalized stack's axis is a percentage, and the channel says so rather than the stack.**
  `guideFormat` asks the definition in front of it:
  `if (isPositionFieldOrDatumDef(fieldOrDatumDef) && fieldOrDatumDef.stack === 'normalize' && config.normalizedNumberFormat) { return numberFormat({type: 'quantitative', config, normalizeStack: true}); }`.
  So the format is written wherever the word appears, on the channel it appears on, whatever the
  chart makes of it — and the `type: 'quantitative'` is *passed* rather than read, so the field's own
  measure never enters into it.

  This compiler read the resolved stack instead and required the channel to be the one that stacks.
  The two agree on the ordinary normalized bar chart and part company as soon as the word lands
  somewhere it cannot act: a `stack` on the categorical axis of a bar chart is not a stack Vega-Lite
  builds — the emitted transform still says `offset: "zero"` — and upstream formats that axis
  regardless.

  Two halves of the same rule that are easy to lose. The second test is a **truthiness** one, so a
  theme setting `normalizedNumberFormat` to the empty string is asking for no percentage rather than
  an empty one. And it is a `return` **above** the bucketed-instant branch, so a temporal axis
  carrying a normalized stack shows percentages and no dates.

  `a-normalized-stack-is-a-percentage` and `a-normalized-stack-with-no-percentage` are new. Three of
  four mutants are killed; the fourth is the ordering, which no fixture can hold yet — the only chart
  that reaches it labels dates with a number specifier, and a `%` at the end of a time specifier is
  dropped by d3 where this engine keeps it. The sweep case covers it meanwhile. **The last 2 of the
  encoding sweep's differences close with this: 9250 of 9274 agree and none differ.**

- **A discrete axis with a format specifier uses it.** `tickFormat` in `vega-scale` picks the
  formatter by asking whether the scale has a `tickFormat` of its own, which only a continuous one
  does:

  ```js
  else if (scale.tickFormat) {
    // if d3 scale has tickFormat, it must be continuous
    const d = scale.domain();
    format = locale.formatSpan(d[0], d[d.length - 1], count, specifier);
  }
  else if (specifier) {
    format = locale.format(specifier);
  }
  ```

  so a band or point scale falls past the span-resolved branch and uses the specifier **as written**.
  Only an axis that states no specifier keeps its domain's own values, by the `defaultFormatter`
  above both arms. This engine read that as "a discrete axis never consults a format", and said so in
  a comment: a band axis of 1, 2 and 3 asked for `.0%` kept its numbers where upstream reads
  100%, 200%, 300%.

  Two details it would be easy to get half right. The value is **coerced**, as d3 coerces it, so a
  band of words asked for `.0%` reads `NaN%` on every tick — which is upstream's answer, and looks
  like the mistake it is, where quietly printing the words back looks like the axis was never asked.
  And the specifier is used plainly rather than span-resolved: a discrete domain has no span to
  resolve a missing precision against, so `s` takes d3's default six significant digits where a
  continuous axis would derive one.

  The spoken caption had the same gap for the same reason and is fixed with it, so what a listener
  hears is what the axis shows.

  `axis-format-on-a-discrete-scale` is new and holds all five cases, including the two that must not
  move. 214 Vega differential fixtures.

- **A bandwidth has to come from a band scale.** `defaultSizeRef` is handed the *offset's* scale
  where there is one — `defaultSizeRef(vgSizeChannel, offsetScaleName || scaleName, offsetScale || scale, …)`
  — and only reaches for a bandwidth once it has asked what that scale is:
  `if (scaleType === 'band') { …bandwidth… }`. Everything else drops out of that chain onto the tail
  a mark with no usable band size takes, which is a step less two.

  This compiler read "there is an offset channel" as "there is a band to measure". That holds for the
  offset scales a chart usually has and fails the moment one is continuous — a grouped bar offset
  along a *number* rather than a category. `bandwidth()` of a linear scale is **0** in Vega, so those
  bars were drawn with no width at all.

  `a-bandwidth-needs-a-band-scale` is new: the same chart offset by a number and by a category, so
  what decides the answer is the scale's kind rather than the offset channel's presence, and a third
  row with no offset that takes its own band. **The last 4 of the encoding sweep's differences that
  this change owns close with it**; 9248 of 9274 agree, and the 2 left are a normalized stack's axis
  format.

- **A counting aggregate answers with a number, whatever the column it counted was.** `count`,
  `distinct`, `valid` and `missing` reduce a group to a tally, so a `type` the chart stated is about
  the wrong thing — it describes the column going in where what comes out is a count. Upstream
  overrides it and says so:
  `if (type !== 'quantitative') { if (isCountingAggregateOp(aggregate)) { log.warn(…); fieldDef.type = 'quantitative'; } }`.

  Left as stated, the channel keeps a band or an ordinal scale where upstream builds a linear one,
  and everything hung off that scale follows: the axis flips to the other side, a legend becomes a
  gradient rather than a row of symbols, and a bar takes a bandwidth it has no band for.

  Only those four operations, and only over a stated type that is not already quantitative — a `sum`
  or a `mean` leaves the stated type alone, upstream's test being `isCountingAggregateOp` rather than
  "is an aggregate". That is also why it went unnoticed: where no type is stated the inference here
  already answers quantitative for *any* aggregate, so the two agreed everywhere until a chart said
  otherwise. The diagnostic upstream logs is emitted too.

  `a-counting-aggregate-is-a-number` is new and draws all three cases, the `mean` included.
  **28 of the encoding sweep's 34 differences close with this**; 9244 of 9274 agree.

- **A bin suffix is not a suffix.** Upstream's `vgField` keeps them as two parameters and applies
  them by different rules: a plain `suffix` names a column something *else* wrote beside this one —
  a stack's `_start` and `_end` — and is appended whatever the definition is, while a `binSuffix`
  names one of the columns the bin itself produced and is honoured only `if (isBinning(bin))`. A
  column that **arrived** bucketed is not a binning, so the bin suffix is dropped: its name is
  simply its own, there being no `_end` or `_mid` for a transform this chart never ran.

  Collapsed into one parameter, those columns were invented. Stacking a path mark imputes over the
  bucket as a key, and a key has to be a single column, so upstream writes the bucket's midpoint out
  first — for a pre-binned one that formula is the no-op `0.5*lo + 0.5*lo` written back over `lo`,
  emitted all the same because the impute is keyed on the column it names. This compiler skipped the
  formula, having read the rule as applying to its own bins only, then keyed the impute and grouped
  the stack on a `lo_mid` nobody had written, and drew the path from it too.

  A bucketed **instant** keeps the distinction in its own smaller way: its time unit did write an
  `_end`, so a bin suffix of `end` still reaches it, while `range` and `mid` — columns only a real
  bin produces — are excluded by name.

  One call site had already worked the rule out and written it by hand, guarding on `bin != null`
  because `vgField` would otherwise have invented a `value_mid` for unbinned fields. That guard is
  now the parameter's job, and it was wrong in the case it was written for: `bin != null` is true of
  a pre-binned column as well.

  `a-bucket-with-two-columns-of-its-own` grows the two stacked rows this needs, and the `stack: null`
  that fixture carried to hold this defect out of the previous change is removed.

- **A bucket that arrived bucketed keeps its far edge in a second column, and a point sits between
  the two.** `valueRefForFieldOrDatumDef`'s `else if (isBinned(bin))` interpolates between the
  channel's own field and the *secondary channel's* field — not between a field and an `_end` beside
  it, which is what a bin this compiler asked for has and a pre-binned column does not. That is the
  whole reason `bin: "binned"` requires an `x2`.

  The **rect** path has read the pair all along — `rectBinPosition`, which is what makes a
  histogram's bars span their buckets. The **point** path had no branch for it at all, so it fell to
  the plain field reference and drew the mark on the bucket's near edge: an area or a line over data
  that came pre-bucketed was half a bucket to the left of where upstream draws it, all the way along.

  Two things it must not do, and the fixture pins both: a `bandPosition` of 0 asks for the near edge
  by name and gets the plain column back rather than a signal computing it, and a bucketed column
  with no second channel has no far edge to interpolate towards, so the mark stays where it was.
  Upstream warns there; this does not, for the reason already recorded against
  `cannotApplySizeToNonOrientedMark` — the encoder reaches no diagnostic collector.

  `a-bucket-with-two-columns-of-its-own` is new. Found by a fixture rather than by the schema sweep,
  which compares emitted specifications one mark type at a time and never paired a pre-binned channel
  with its secondary.

- **A stated `orient` is an argument to the rule that decides orientation, not a way past it.**
  Upstream's own comment on the call says so — "set orient, which can be overridden by rules as
  sometimes the specified orient is invalid" — and only two of the blocks in `orient()` ask for the
  stated value: the ranged bar's, where the direction is genuinely ambiguous, and the line's.
  Everything else answers from the encoding and then *logs* that it overrode what the chart asked
  for. This compiler took the stated value first and inferred only in its absence, which is the same
  answer wherever a stated orientation happens to be reachable and the wrong one everywhere else.

  The blocks are a `switch` whose cases all fall through, so which of them a mark reaches is the
  whole of the rule: a text mark tries the bar's rules, then the rule's, then the area's, then the
  line's, and stops at the first that answers. Flattened into one pass, a mark collected the wrong
  blocks — an area ranged along y was measured by the *bar's* ranged rule, which asks whether the
  other channel is a number, where upstream asks only whether this one arrived bucketed. A mark that
  matches no block at all — an arc, a trail, a geoshape — is vertical, by the `return 'vertical'`
  under the whole switch. A **trail** is not a line here: one that states `horizontal` is vertical
  anyway.

  `an-orientation-a-mark-cannot-state` is new: the trail, a bar over a bucketed column whose first
  block settles it before the stated value is read, and a ranged area that cannot choose where a
  ranged bar can. **The last of the Vega-Lite sweep's differences closes with this; all 8484 agree.**

- **A size stated as zero is not a zero-width mark; it is a mark with no usable size.** Upstream
  tests the size it resolved for *truth* rather than for presence, twice on the way down:
  `if (encoding.size || markDef.size)` decides whether to build a size at all, and
  `else if (bandSize)` in `defaultSizeRef` decides whether to write the one `getBandSize` returned.
  A falsy number fails both.

  So `{"type": "bar", "size": 0}` falls past everything — past the bandwidth its band would have
  given it, past `continuousBandSize` on a quantitative axis — onto the tail a mark with no size of
  any kind takes: `getViewConfigDiscreteStep(config.view, sizeChannel) - 2`, which is 18. This
  compiler read the size for presence and drew the invisible mark the number literally asks for. The
  same rule governs a `width` or `height` on the mark and a `continuousBandSize` configured as zero.

  Three things it deliberately does not change. An `encoding` of `{"value": 0}` is tested as
  `encoding.size`, a channel definition, and an object is true whatever number it carries — that bar
  really is invisible. A falsy `size` beside a truthy `width` comes out the width's, because once
  the `size` is falsy `getBandSize` does run and it reads the Vega name first. And the mark is still
  centred in its band, since `defaultBandAlign` asks whether the band size is *relative* and zero is
  a number.

  `a-size-stated-as-zero` is new and covers all five. **2 of the Vega-Lite sweep's differences close
  with this**; 8483 of 8484 agree.

- **Centred is what the channel came out as, not what the default was.** Upstream chooses the Vega
  channel first — `left` is `x`, `center` is `xc`, `right` is `x2`, and the same three down the other
  axis — and only then asks whether that channel is a centre:
  `const center = vgChannel === 'xc' || vgChannel === 'yc'`. A centred rect-like mark is placed at
  its band's middle, `band: 0.5`, where one left to fill the band is placed at the leading edge with
  no band at all.

  This engine read the *default* alignment instead of the resulting channel, so a bar that asked to
  be centred was written under `xc` — the channel that means the middle — with its position still at
  the edge. The two disagree exactly when a mark states an `align` or a `baseline` its band would not
  have given it.

  `aligned-in-its-own-band` is new: a bar centred, a bar aligned right and a tick with a middle
  baseline, so the channel and the band are both drawn. **4 of the Vega-Lite sweep's differences
  close with this**; 8481 of 8484 agree.

- **A position reads Vega's name for its channel before Vega-Lite's.** `pointPositionDefaultRef`
  asks `getMarkPropOrConfig(channel, markDef, config, {vgChannel})`, and that reads `mark[vgChannel]`
  before `mark[channel]`. For a polar channel the two names differ — a radius is Vega's
  `outerRadius` and an angle its `startAngle` — so a text mark's radius is its `outerRadius` where
  it states one and its `radius` otherwise, the former winning when both are written.

  `outerRadius` is the documented alias for `radius`, and reading only the Vega-Lite name left the
  label unplaced: upstream writes a `radius` beside the `outerRadius` it passes through to Vega, and
  this engine wrote only the pass-through. For `x` and `y` the two names are the same and nothing
  changes.

  `text-placed-by-an-outer-radius` is new: a pie with its slices labelled by a `radius`, its values
  labelled by an `outerRadius`, and a third layer stating both so that which one wins is drawn as
  well as declared. **4 of the Vega-Lite sweep's differences close with this**; 8477 of 8484 agree.

- **A domain's rows are chosen by the configuration's `invalid`, never by the mark's.**
  `assembleDomain` asks `getMarkConfig('invalid', markDef, config)` — `getMarkConfig`, not
  `getMarkPropOrConfig`. The two differ in exactly one way and it is the one that matters here:
  `getMarkPropOrConfig` reads `mark[channel]` first and falls through to the configuration, while
  `getMarkConfig` reads **only** the configuration chain — a style block, `config[marktype]`,
  `config.mark`. So an `invalid` written on the mark definition never reaches the choice of which
  rows a domain is measured over, and one written in the configuration does.

  Measured across all four modes and both mark kinds: the same `break-paths-show-domains` gives a
  point's domains `data_0` from the mark definition and `source_0` from `config.mark`, and the same
  `break-paths-filter-domains` gives a line's domains `data_0` from the mark definition and a
  `data_1` of its own from the configuration. The two cells where they differ are exactly the two
  where upstream's own table has the marks and the scales wanting different rows.

  **Both sides** of that comparison come from the same value, too. This engine tested the mark
  definition's answer for the marks against the configuration's for the scales, which is not the
  same test and gets the common case wrong: a point whose mark definition says `invalid: null` has
  no filter to sit below, and asking for one put a dataset in the specification that upstream does
  not write. `getScaleDataSourceForHandlingInvalidValues` is ported whole now rather than as two
  flags that can disagree.

  `invalid-on-the-mark-definition` is new and is the pair of `invalid-break-paths-domains`: the same
  two modes by the other route, neither needing a second dataset where the configuration's need one
  apiece. **12 of the Vega-Lite sweep's differences close with this**; 8473 of 8484 agree.

- **`cornerRadiusEnd` is a bar's word and nothing else's.** `initMarkDef` guards the whole rule with
  `if (markDef.type === 'bar' && markDef.orient)`, so an area, a point, a tick or a rule that asks
  for one is compiled as though it had not — upstream emits no corner property at all for them. This
  compiler wrote `cornerRadiusTopLeft` and `cornerRadiusTopRight` onto every mark type there is, and
  the two corners then rounded whatever the mark happened to be.

  A **ranged** bar is the second half of the same rule. One whose far end is an `x2` or a `y2` has
  two ends of its own and no *far* one to single out, so upstream writes the plain `cornerRadius` —
  all four corners — in place of the pair.

  `corner-radius-end-only-a-bar` is new: an area, a point and a tick all asking for one and getting
  nothing, layered with a ranged bar that gets all four corners. **44 of the Vega-Lite sweep's 67
  differences close with this**, which is 8461 of 8484 specifications agreeing.

- **A plotting area is never negative.** `viewSizeLayout` measures the root group as
  `Math.max(0, group.width || 0)` and writes the answer back into the `width` signal, so a
  specification asking for a width of -4 gets a plotting area of zero — and every scale ranging over
  `"width"` gets `[0, 0]` with it. This engine clamped only the *fitted* branches, so a declared
  negative size reached the scales intact and a band scale divided it up: a bandwidth of 0.878 where
  upstream's is 0.

  The clamp is where every measurement downstream reads it rather than in each of them, which is
  where upstream puts it too. `view-size-degenerate` is new: a chart -4 wide and -12 tall, whose
  bars are lines and whose bottom axis is a point.

- **A mark's config reaches every channel, because it is folded into the encode.** Upstream does not
  read a mark's defaults channel by channel: `applyDefaults` builds
  `extend({}, config.mark, config[type])`, drops each key the mark's own encode already mentions,
  turns the rest into `{value: …}` — or `{signal: …}`, which goes to `update` rather than `enter` —
  and merges them **beneath** the mark's own blocks. Every channel then finds its default through
  the one path it already uses for everything else.

  This engine asked a hand-written accessor instead, and a channel whose call site never asked got
  nothing: **19 of the 57** a mark config can carry — `blend`, `angle`, `interpolate`, `fontWeight`,
  `xc`, `yc`, `x2`, `tension`, `shape`, `defined`, `scaleX`, `scaleY`, `limit`, `dir`, `lineHeight`,
  `orient`, `radius` and the two paints. Each worked when the mark stated it and was ignored when a
  theme did, which is the difference between a chart and the same chart under someone's house style.

  **Two loops, not one.** The mark's own config blocks carry the paint pair's rule — a `fill` or a
  `stroke` is skipped when the encode mentions *either*, so a mark that states only its stroke does
  not take the config's fill — and the `style` blocks that follow do not. Merging them into one loop
  drops a Vega-Lite plotting area from the scene: it is a group styled `cell` whose block fills it
  transparent and outlines it grey, and a chart that hides the outline with `stroke: null` has not
  asked for the fill to go too. Caught by `concat-shared-transform` and `trellis-header-label-expr`.

  **A `path` is stroked.** Writing Vega's per-type defaults down as the config blocks they are —
  rather than as arguments threaded into a colour lookup — is what showed two of them to be wrong:
  `path: {stroke: defaultColor}` and `shape: {stroke: defaultColor}`, where this engine gave both a
  fill. Probed: upstream draws `<path … stroke="#4c78a8"/>` for a path mark that paints nothing
  itself.

  `config-marks` carries four more marks, one per route: a symbol taking its `shape` from the
  config, a text its `fontWeight` and `angle`, a line its `interpolate`, and a path taking the
  stroke. **368 of the sweep's differences close with this; 7479 of 7479 charts agree.**

  **API:** `MarkSpec.configBelowDefaults` and `configAboveDefaults` are gone — a mark's defaults are
  in its encode now, where upstream puts them. `EncodeSpec.withDefaults` is the fold.

- **Centring a trellis requires an alignment, and a falsy `columns` is one row.** Four defects in the
  grid a `layout` lays out, all cited to `vega-view-transforms`' own `gridLayout`.

  **Centring requires an alignment.** Upstream's centring steps read the alignment flag —
  `if (alignCol && get(opt.center, Column) && nrows > 1)` — and the branch an *unstated* `align`
  takes begins `for (alignCol = false, …)`, clearing it. So `align: "none"` and no `align` at all are
  the same branch, and neither centres anything. This engine read an absent `align` as `each`, so
  `center: true` nudged every short cell to the middle of its row where upstream leaves it alone.
  The two arrangements differ by exactly the slack.

  **A falsy `columns` means one row.** `ncols = opt.columns || groups.length`: zero, or none at all,
  puts every cell in a single row. Coercing it up to one turned `columns: 0` into a single tall
  column, which is the opposite arrangement — 322 units wide where upstream draws 1942.

  **A sizeless cell flushes to nothing.** `bboxFlush` is `(0, 0, item.width || 0, item.height || 0)`
  and has no fallback. Falling back to what the cell drew was a guess, and it is the one arrangement
  in which `flush` and `full` cannot differ: measured, a trellis of sizeless cells came out
  identical to its own `full` layout here where upstream drew it 624 units narrower.

  **A legend's grid says `each` itself.** The first of those changed what an unstated alignment
  means, and a legend was relying on it: upstream's legend layout hard-codes `align: Each` in the
  parameters it builds and its default configuration carries `legend: {gridAlign: 'each'}`, so the
  legend now says so rather than taking the grid's own answer. A stated `gridAlign`, from the legend
  or from `config.legend`, still wins.

  `layout-center` carries three more grids, one per rule, and each of the four mutants is killed by
  it. **The sweep is back to 100%: 4733 of 4733.**

- **An axis reads `tickOffset` whatever its scale, and `position` only from itself.** Three defects
  in how an axis meets the `config` block, found by sweeping the config route and all three cited to
  upstream's source rather than inferred from the drawing.

  **`tickOffset` is not a band property.** Upstream reads it in `tickBand(_)` whatever the scale is
  and hands the same offset to the tick mark and the label mark alike; only the *band position* it
  sits beside needs a band to multiply. Here it was added inside the band offset, which answers zero
  for everything but a band scale — so a linear, log, time or point axis given one ignored it
  entirely. Probed: upstream moves a linear axis's ticks and labels by exactly the offset and leaves
  its domain line where it was.

  **`position` comes from the axis, never from the config.** Every entry in upstream's
  `buildAxisEncode` is read through `lookup(spec, config)` except this one, which is written
  `value(spec.position, 0)` — straight off the specification with a literal zero behind it. This
  engine read it from the merged defaults, so a theme setting `config.axis.position` moved every axis
  in the chart and upstream moved none of them.

  **The band correction is a config block, not a fallback.** Vega's own default configuration is
  literally `axisBand: {tickOffset: -0.5}`, and `axisBand` is the **last** block
  `extend({}, axis, xy, or, band)` merges — so it beats `config.axis.tickOffset` rather than losing
  to it. Here the `-0.5` was a fallback below the whole chain, reached only when nothing else set a
  `tickOffset`: the same answer for an axis that sets its own, and the wrong one for a theme that
  does. It now sits where upstream puts it, with a specification's own `config.axisBand` still
  winning over it.

  `config-theme` carries all three: the linear axis takes the theme's `tickOffset` while both band
  axes keep the correction, the theme's `position` moves nothing, and the top axis's own `position`
  moves that axis. Each of the three mutants is killed by it. **The sweep is back to 100%: 4702 of
  4702.**

- **A graticule's `extent` is a pair of corners, and twelve projections nobody was comparing.**
  `extent` was read as a flat run of four numbers, where the schema declares `[[x0, y0], [x1, y1]]`
  and `extentMajor` and `extentMinor` three lines away already took that shape. No specification
  writes the flat form, so an `extent` was ignored in silence and the graticule ran to the pole.

  It surfaced because of the fixture that should have caught it years ago. `projection-families`
  draws twelve projections over one graticule, and each of its `geopath` transforms named no
  `field` — a **mark-level** transform visits scene items rather than rows, and `geopath` with no
  field falls back to the identity accessor, which hands a scene *item* to a path generator that
  wants geometry. Upstream answers that with an empty `d` attribute. So upstream drew twelve empty
  outlines, this engine drew twelve empty outlines, and the fixture named after the twelve
  projections compared nothing but the four cities on top of them. Giving it `"field": "datum"` is
  what makes it a fixture.

  Two more things had to be true for the drawing to be comparable, and both are what a real chart
  does. The graticule stops at 60 degrees north and south, because `conicConformal` is infinite at
  one pole: taken to the default extent it draws a line half a million pixels long, and a canvas a
  million pixels wide is measured in units where the last digit of a double outweighs the
  comparison's tolerance. And each panel **clips**, without which a projection that overruns its own
  box paints over its neighbours and the chart sizes itself to whichever of the twelve reaches
  furthest.

  What that buys: a mutant that moves the gnomonic's clip cap from 60 degrees to 50 is now caught,
  where before it changed nothing this corpus could see — `geopoint` places a city whether the
  projection would clip it or not, so the cities could never have found it.

- **A projection's `angle` is d3's, and upstream never reaches it.** Every `d3-geo` projection has an
  `angle` setter — a rotation of the *plane* after the projection — and `vega-geo`'s projection
  transform forwards the nineteen names `vega-projection` exports as `projectionProperties`, which
  does not include it. Probed: a projection given an `angle` of 30 places every point exactly where
  it did without one. This engine applied it, so a map upstream draws upright came out turned, and
  every mark on it moved.

  Found by reading rather than by the sweep: the schema does not declare `angle` either, so no sweep
  driven by it can reach the property. `angle` is now reported as a property this engine deliberately
  does not apply, with the reason, rather than silently dropped — the parser already had the
  machinery and this is the first projection property to need it. `projection-angle` is new: the same
  mercator twice, one of them asking for 30 degrees, landing exactly on top of each other.

  **API:** `ProjectionSpec.angle` and `ProjectionDefinition.angle` are gone. A specification may
  still carry `angle`; it is read, reported and not applied, which is upstream's behaviour minus the
  silence.

- **A `NaN` in an outline is a coordinate to step over, not a reason to throw the outline away.**
  Upstream never re-reads a path it generated: a projected geometry stays a *generator function* on
  the scene item, and the bound context and the renderer consume its calls. Here it becomes a path
  **string** and is read back to be measured and drawn, so a coordinate upstream merely skips arrives
  as three letters — and the reader stopped at the first of them. A mercator at `scale: 0` writes a
  polygon that begins `M100,NaN`, which left an empty outline where upstream measures a point.

  Two halves, both of them round-trip invariants. The reader accepts `NaN` and `Infinity` where a
  number is expected, because they are words this engine's own writer emits; anything else malformed
  still stops the reading, which is what the warning at the call sites is for. And the bounds walk
  takes a point **one axis at a time**, which is what `Bounds.add` in `vega-scenegraph` does — four
  independent comparisons, every one of which a NaN loses, so the axis it is on is left as it was
  while the other still widens. Taking the point as a degenerate rectangle and unioning it put the
  NaN through `min`, which answers NaN, and poisoned the whole outline.

  `projection-degenerate` is new: a mercator at `scale: 0`, which collapses the world onto its own
  translate and clips to a rectangle of width zero, and a stereographic at `clipAngle: 0`, which
  stops clipping to a cap and puts its own antipode — where the formula runs to infinity — back
  inside the map. **The projection sweep's last three differences close with this: 4104 of 4104
  charts agree.**

- **A stream that transforms a point transforms the marked ones too.** Circle clipping emits its
  crossings as `point(x, y, 2)`, a marker `clipRejoin` reads to tell a ring that closes on itself
  from one whose two ends merely landed together. It belongs to the clip stage and is meaningless
  past it: d3's transform stream declares `point(x, y)` and JavaScript drops the third argument on
  the floor, so a crossing is projected like any other vertex.

  Here `DelegatingStream` forwards the marked form **unchanged**, which skips the subclass's own
  `point` — so the one point a clip circle *put* on a line arrived at the path unprojected, in
  radians: `L0.894,0.647` where upstream had `L174.636,-12.315`. A gnomonic map's border ran to the
  top-left corner of the chart.

  Only `precision: 0` showed it. The resampler is not built on the delegating stream and routes a
  marked point through the same projection as any other, so every precision but zero hid it — and
  zero is the one a chart asks for when it wants the raw vertices and nothing interpolated. Both
  transforming streams are on a base of their own now, which is d3's `transformer`: the resampling
  one and the rotation, which sits before the clip and so had never met a marker. A new fixture,
  `projection-precision`, draws the same three lines twice through a gnomonic and twice through an
  orthographic, once at each projection's default and once at zero: every line leaves the cap those
  two clip to, so every one of them ends on a point the clip put there.

- **An identity projection is not a sphere with the globe switched off.** `d3-geo`'s identity
  projection is an affine transform — `transform(postclip(stream))` — with five setters: `scale`,
  `translate`, `reflectX`, `reflectY` and `clipExtent`. It has no clip angle, no centre, no rotation
  and no `precision`, and `vega-geo` applies a projection property only where the projection has a
  setter of that name (`set` is `if (isFunction(proj[key])) proj[key](value)`), so all four are
  dropped in silence upstream. Here the identity projection is the spherical one with a flag, so it
  had every setter there is and honoured all four: a `clipAngle` clipped a floor plan to a circle, a
  `center` or a `rotate` turned it.

  The fifth thing it does not have is not a property and so could not be dropped like one: **there is
  no resampling stage**. This one defaults to a threshold of 0.5 and subdivides every segment against
  a *great-circle* midpoint — of coordinates that are already on the page. A straight edge from
  `[-100, 20]` to `[-60, 20]` came out 1.7 pixels taller than the two points it joins, and a polygon
  spanning the width of the world 40 wider than its own corners. Small geometry hid it: the existing
  fixture spans 40 units and bulges by less than the comparison's tolerance.

  `identity-projection` draws the same wide geometry twice, once plainly and once through a
  projection that also asks for a clip angle, a centre, a rotation and a precision, and the two land
  exactly on top of each other. **63 of the projection sweep's 68 differences, closed by this**;
  4099 of 4104 charts now agree.

  Holding it needed the fixture to draw at all. `identity-projection` and `config-group-projection`
  put a mark-level `geoshape` on a **`path`** mark, and a `geoshape` writes `shape` where a `path`
  mark reads `path` — so upstream emitted six empty `d` attributes, this engine emitted six empty
  outlines, and the two agreed about nothing at zero bounds. Both are `shape` marks now, which is
  the type `geoshape` feeds; every mutant of this change survived the fixture before that and none
  survives it after. A fixture drawing nothing is not a fixture, and the two that were are the two
  that covered the projection this change is about.

- **`nice` reaches a quantize scale.** Upstream applies it by **capability** rather than by scale
  type — `configureScale` tests `_.nice && scale.nice` — and d3 gives a quantize scale a `nice`
  because it rounds the linear scale it is built on. This applied `nice` only where a continuous
  scale was resolved, so a quantize scale kept the raw extent: `[8, 95]` where upstream has
  `[0, 100]`. The cut points move with the domain, so four of five values change bucket, and an axis
  over it labels nine ticks where upstream labels eleven. It reaches that scale and no other: probed,
  a threshold, quantile or bin-ordinal scale asking for `nice: true` keeps its domain exactly as
  given, having no `nice` to call. `binned-scales` carries the same quantize scale with and without
  it, an axis over each, and a row of symbols placed by each.

  The schema property sweep now agrees with upstream on all 2999 charts it compares.

- **An axis whose scale can place nothing still draws its spine and its title.** A log scale whose
  domain touches zero really is unusable, and upstream agrees — every `scale(x)` on one answers
  null. But upstream *has* the scale all the same, so the axis that names it draws its line and its
  title with no ticks between them, and only the marks go missing. This refused to build the scale
  at all, which took the axis with it and reported two further errors for the encodings that named
  it: a chart upstream draws became no chart and three complaints about this engine. The scale is
  now built and a warning takes the error's place, `isValid` already making every position a NaN —
  the same nothing upstream's null is. `log-scale` carries a scale with a domain of `[0, 900]` and
  the axis that names it.

- **A log scale's `base` decides its ticks, never its geometry.** d3 transforms a log scale by the
  **natural** log whatever base was asked for — `base` reaches the ticks, the labels and `nice` and
  nothing else. This divided the transform by `ln(base)`, which is the same answer for a sane base,
  because a continuous scale normalises between its transformed ends and a constant divisor cancels.
  It stops being the same answer exactly where the constant stops being one: a base of 0 makes
  `ln(base)` negative infinity and every position `-0`, a base of 1 makes it zero and every position
  infinite, a negative base makes it NaN. `isValid` then required `base > 1` on top, so the scale
  refused outright. Between them a chart upstream draws perfectly well lost its marks, its axis and
  its own size — probed, upstream maps 3 to 120 and 900 to 0 for bases 10, 0, 0.5, -4 and 1 alike,
  and only the *ticks* tell them apart.

  The ticks were a second guard on the same number. `logTicks` short-circuited `base <= 1` to
  nothing, where d3 tests the base by **shape** rather than by size: `!(base % 1)` picks the integer
  branch and everything else falls to the other. This engine's port of both branches was already
  faithful, the fallback included, and the guard simply stopped it running. Base 0 takes the integer
  branch, generates nothing there because `k < base` never runs, and falls through the *fewer than
  half the count* fallback to linear ticks across the domain — upstream's `[100, 200, … 900]`, which
  this returned nothing for. Base 0.5 reaches the other branch through a negative count, and base 1
  and a negative base through a NaN one; all three correctly yield nothing.

  `scale-log-padding-0.5` went with them, padding being computed in the transformed space. Five of
  the schema sweep's six differences down to two, and `log-scale` carries a base of 0 and a base of
  a half beside its ordinary one.

- **`zero` folds into a discretizing scale's domain.** `configureDomain` applies it by scale
  *option* rather than by scale type, so a threshold, quantile or bin-ordinal scale that asks for
  `zero: true` gets the same per-end treatment a linear one does — and this applied it only where a
  continuous domain was resolved, so those three ignored it.

  On a threshold scale it is the **cut points** that move: probed, `[20, 50, 80]` with `zero: true`
  is reported by upstream as `[0, 50, 80]`, which puts every value below the old first cut into a
  different bucket. In the sweep's chart that was a symbol thirty units up the plot from where
  upstream draws it, not a shade of colour. A domain whose low end is already negative is left
  alone, `[-5, 50, 80]` staying as it is, because the rule moves only a positive low end and a
  negative high one.

  Applied **positionally**, to the domain as written rather than to a sorted copy: a quantile scale
  given the literal `[60, 8, 31]` comes back from upstream as `[0, 8, 31]`, the 60 replaced where it
  stood rather than after sorting. `binned-scales` carries the threshold case.

- **An axis over an ordinal or an identity scale draws its ticks.** Both drew nothing at all:
  `generatedTicks` had a branch for band, point, linear, transformed, time and the binned four, and
  answered null for these two — so the guide was a bare line, or not even that.

  Three things were missing, and the third only showed once the first two were right.

  `IdentityScale` **discarded its declared domain**, holding `[0, 1]` whatever the specification
  said. d3 gives `domain` and `range` the same array and then makes the scale `linearish`, so an
  identity scale ticks exactly as a linear one does and formats its labels by the same
  step-derived precision. It keeps the domain now — except where none was written, which is how the
  commonest identity scale of all is spelled, `{"name": "pos", "type": "identity"}`, and where d3
  defaults to `[0, 1]` rather than refusing.

  The **ticks** themselves: an ordinal axis is ticked with its domain values at their range
  positions, and `tickCount` does not thin them — probed, `tickCount: 2` over a three-value domain
  still labels three. An identity axis is ticked like a linear one, each tick at the value itself.

  And the **spine**: `rangeEnds` had no branch for either either, so the domain line ran the whole
  height of the plot and the axis title was centred on that rather than on the axis — twenty units
  out. Upstream asks the scale for range positions 0 and 1, which for an ordinal range of `[10, 40,
  80, 118, 90, 30]` is 10 to 30 and deliberately not its widest extent.

  Giving the scale a domain also changed what a **screen reader** hears, which the guide-caption
  gate caught: upstream's `domainCaption` has no identity case, so one falls through to the
  continuous branch and is read as "values from 1 to 5". This said "the values themselves", the
  phrasing for a scale believed to have no domain to describe.

  Fifteen of the sweep's differences down to seven.

- **A discretizing scale takes a range keyword.** `range: "height"` on a quantize, threshold,
  quantile or bin-ordinal scale was refused outright — "needs an explicit range array or a scheme" —
  where upstream resolves the keyword *first* and then asks what kind of scale wanted it. Probed: a
  quantize scale over `range: "height"` in a hundred-tall view reports a range of `[100, 0]` and
  buckets into it quite happily, and so do the other three.

  A refused scale takes its axis with it — `VEGA_SCALE_NOT_BUILT`, no ticks, no labels, nothing
  drawn — so the cost was a whole axis rather than a wrong colour. `binnedRange` accepted only a
  literal or a scheme; `numericRange` beside it has always known how to resolve `width` and `height`,
  and it was simply never asked. The direction comes out right by the rule already there: a keyword
  descends for a continuous scale and ascends for a discrete one, and only `bin-ordinal` of these
  four is discrete.

  Found by the schema sweep's new scale families, where every property of the quantize family
  differed alike — the sign that the base chart was already wrong before anything was swept. Twenty
  differences down to fifteen; the one quantize case left is a different defect, `nice: true` on a
  quantize scale.

- **The sweep reads every scale type, not just the band one.** A scale is a `oneOf` of twelve
  branches in the schema and `propertiesOf` had always taken the band one, so a `base` belongs to a
  log scale, an `exponent` to a power one and a `constant` to a symlog — and nine properties were
  reachable through no family at all: those three with `clamp`, `zero`, `nice`, `bins`,
  `domainImplicit` and `interpolate`. Each scale type has its own base chart now, with data that
  suits it and an axis drawn against it, so the ticks it generates and the labels they carry are
  compared too. **3022 charts, up from 2861.**

  `nice` had been skipped as "not honestly enumerable", which was true of one merged property table
  and not of a branch: per type it is a boolean, and on a **time** scale it is an enum of eight
  intervals. `interpolate` is skipped here and named — what a scale may interpolate *through*
  depends on what its range is made of, and every base here ranges over pixels; sweeping d3's
  interpolators at one produced `WebKitCSSMatrix is not defined`, which is a headless *oracle* rather
  than upstream refusing a chart, and would make this corpus say different things on different
  machines. It wants a colour-ranged base, which is its own change.

  The widening found **twenty differences in five causes**, all real:

  * a **quantize** scale refuses a range *keyword*. `range: "height"` is rejected here — "a
    'quantize' scale needs an explicit range array or a scheme" — where upstream resolves the keyword
    to `[100, 0]` first and buckets into it quite happily. The scale is never built, so the axis that
    names it is skipped, which is why every property of that family differed alike;
  * an axis against an **ordinal** or an **identity** scale draws no ticks and no labels. Both scales
    *are* built; `generatedTicks` has no branch for either and answers null. Probed on minimal
    specifications: upstream labels an ordinal axis with its domain values and an identity axis with
    continuous ticks across the domain. Quantile and bin-ordinal axes already agree, so this is two
    scale types and not five;
  * a **threshold** scale with `zero: true` folds zero into its domain upstream — `0, 50, 80` where
    this engine keeps `20, 50, 80`;
  * a **log** scale with a degenerate `base` — zero, a half, a negative — generates a different tick
    sequence here;
  * a log scale's `padding` moves an axis tick by a unit.

  Recorded rather than fixed in this change: the sweep is a measurement, and each of those is its
  own defect with its own fix.

- **The sweep reads the vocabularies upstream keeps in code, not only the ones its schema states.**
  The schema had been the sweep's whole source of values, and 121 of its 209 skips shared one
  reason: "the schema declares no enumerable value here". That sentence covered two unlike things. A
  property upstream **checks against a table** has a vocabulary — `interpolate` is one of seventeen
  names in `curves.js`, `shape` one of twelve in `symbols.js`, and anything else silently draws
  nothing — and the schema cannot say so, because a custom SVG path is a legal `shape` too. A
  property upstream **passes through** has none: `fontStyle` is concatenated into the CSS font string
  verbatim, so its legal values belong to the text engine and any word invented here would be testing
  the platform.

  The first kind is swept now, from lists **extracted from upstream's own pinned sources and then put
  back through upstream's own lookups** — every name must satisfy `pathCurves` or `pathSymbols` or
  the generator throws, so a broken extraction fails loudly rather than quietly sweeping nothing.
  Nothing is transcribed, so a name added upstream arrives with the next `npm ci`. The second kind
  keeps its skip and now carries its own reason instead of sharing one sentence 121 times.

  Three smaller gaps closed with it. **`strokeDash` was never swept at all**: its `value` branch is a
  bare `{"type": "array"}` and the generator required `items.type === 'number'`, so the one
  array-valued channel there is was dropped from all nine mark types. An axis's `domainCap`, `gridCap`
  and `tickCap` are **stated under another name** — the schema declines to enumerate them and
  enumerates `strokeCap`, the same three words for the same canvas property, so the enumeration is
  aliased rather than copied. And `dir` is a two-valued test in `text.js`.

  **2861 charts, up from 2549**, and the widening found one difference: upstream records `dir: "ltr"`
  where this engine records nothing. `textMetrics` asks `item.dir === 'rtl'`, so left-to-right is
  what every other answer means — probed, the `<text>` element and the bounds are identical with it,
  without it and with no `dir` at all, and only a `limit` makes direction visible by truncating from
  the other end. It joins `strokeCap` and `strokeJoin` in `IMPLIED_BY_ABSENCE`, asserted in both
  directions: the stated default agrees with silence, and an `rtl` this engine missed still fails.

- **A rect is compared by the numbers it carries, not by the box they imply.** `width: -4` at `x:
  40` is a number a specification may write and upstream keeps: the item says exactly that and the
  drawing is `M40,20h-4v30h4Z`, a real rectangle four units to the *left* of the anchor, with only
  the bounding box ordered by `Bounds.set`. This engine already agreed — probed, the scene node
  carries `x = 40.0, width = -4.0` and orders its own box — and the differential harness could not
  see that it did, because it read `node.rect`: the ordered box. A rect written backwards was
  reported as `x: 36, width: 4` against upstream's `x: 40, width: -4`, so the drawing matched and
  the record did not.

  It is a comparison that was **lenient in one direction and wrong in the other**: a regression that
  started normalising these away would have gone unnoticed, and a host reading the scene for a
  tooltip, for hit testing or for an accessibility description sees the item's numbers rather than
  its box. Nothing changes for a rect written the usual way round.

  With this the schema sweep **agrees with upstream on every chart it draws**: 2549 of 2549, with
  four cases set aside and named, each one upstream measuring a shape it refuses to render.

- **A negative symbol size draws nothing, and a trail's zero size is one unit wide.** Two more of
  the sweep's negative numbers, and they are not the same rule twice.

  A symbol's radius is `Math.sqrt(size) / 2`, so a **negative** size is NaN: every coordinate the
  symbol table computes is NaN, the canvas draws none of them, and `Bounds.add` leaves the box
  untouched because every comparison against a NaN is false. Probed on a live view for a circle, a
  square, a triangle and a cross alike — upstream reports the empty bounds it started with. This
  engine clamped the radius to zero, which is what `size: 0` means: a degenerate point at the anchor
  that upstream *does* bound, and that still counts towards the drawing's reach under `autosize:
  pad`. The two answers were one answer here.

  A trail's half-width is the size itself, defaulted the way a path's `scaleX` is — `ts = item =>
  item.size || 1` — so a trail asked for `size: 0` is drawn **one unit wide**, not as a hairline.
  Being a filled shape rather than a stroked one, a width of zero had bounded it flat along its own
  centre line.

  A trail of *negative* size is **stated rather than reproduced**, and joins the two rotation cases
  in `PropertySweepTest.KNOWN_DIFFERENCES`: its outline is a run of arcs of radius -2, and `d3-path`
  refuses one — rendering that chart throws `negative radius: -2`, probed. Only upstream's *bound*
  context survives it, by sampling `r * Math.cos(a) + cx` and reflecting each sample through the
  centre. Those are bounds for a drawing that does not exist.

- **A centre halves the extent a far edge derived, not only an encoded one.** `adjustSpatial` is
  four statements in order, not a set of alternatives:

  ```js
  if (encode.y2) {
    if (encode.y) { … code += 'o.height=o.y2-o.y;'; }
    else { code += 'o.y=o.y2-(o.height||0);'; }
  }
  if (encode.yc) { code += 'o.y=o.yc-(o.height||0)/2;'; }
  ```

  So a far edge written **beside** a near one *replaces* whatever extent was encoded — probed, `{y:
  40, y2: 100, height: 7}` leaves the item with a height of **60** — and everything after it reads
  the replacement. Three things followed from reading only an encoded extent: a mark centred on a
  band written as `y` and `y2` sat a half-height off, a `y2` written *without* a `y` put the mark at
  the far edge instead of an extent back from it, and an area's back boundary was pinned where the
  specification wrote it while its front moved, which is a band of the wrong depth. `areavShape`
  reads `item.y + item.height`, and that `y` is the adjusted one.

  Every corpus missed it because a specification that writes `yc` almost always writes an extent
  beside it. The schema sweep writes one channel at a time, which is what it is for. New fixture:
  `spatial-resolution`, one mark per combination.

- **A series with nothing defined is still a mark.** `defined: false` on every datum leaves
  `d3.line().defined(item => item.defined !== false)` with no subpath to begin, and upstream writes
  the element anyway: `<path stroke="steelblue" stroke-width="2"/>`, an attribute short of a `d`,
  with empty bounds. This engine returned no node at all — for a line, an area and a trail — so the
  mark lost its container, its accessibility description and the colour it carries into a legend.
  It is the same rule a `path` mark already followed for an outline that resolves to nothing.

  The differential harness had **agreed with the wrong answer** here: `expandCurve` fell back to
  reporting the raw item list whenever d3's recorder stayed empty, and the only case it stays empty
  in is exactly this one — so it credited upstream with a full outline upstream never drew. A single
  defined point does not reach that fallback, `curveLinear` emitting a `moveTo` for the first point
  it is given, which is why nothing else in the corpus saw it.

- **The schema sweep swept a cached answer.** `scripts/property-sweep.sh` writes its charts into
  `build/` and then runs `PropertySweepTest` to compare them, and nothing in that task's declared
  inputs mentions the charts — so a second run of a *changed* sweep was served `FROM-CACHE`, the test
  never executed, no report was written, and the script printed the previous run's tally as though it
  were this one's. The `sed` that pulls the report out of the log exits zero when it matches nothing,
  so the guard meant to catch exactly this never fired. The task is rerun explicitly now and the
  report is checked for content.

- **The sweep's position channels, and the two skips that had gone stale.** `x`, `x2`, `xc`, `y`,
  `y2`, `yc`, `width` and `height` were held back as "the geometry the base chart encodes from its
  own data", which stopped being true when each mark type brought its own base chart: what a written
  `x2` or `width` does is upstream's own two-of-three resolution rule, and a swept value replacing
  one side of the pair is the case that rule is *for*. `defined` needed a line or an area to break
  and now has both; `size` needed a symbol. The sweep is 2553 charts, up from 2211, and the widening
  found **eleven** differences in five causes — a series with nothing defined, a negative rect width,
  a negative symbol size, a trail's size floor, and an area's `yc`. Each is its own change.

- **Four mark channels the sweep of every mark type turned up.** An **arc** never read its `angle`,
  so a turned wedge was drawn upright — it is a `markItemPath` channel like a symbol's, not a
  symbol's alone. A **path**'s `scaleX`/`scaleY` read a zero as a zero, where upstream's
  `item.scaleX || 1` draws the path at its own size. An **area**'s `orient` decides which axis its
  second boundary moves along and *only* that one, so one declared horizontal while carrying a `y2`
  draws a line out and back rather than a filled region. And a **rotated mark is bounded by tracing
  its outline**, not by turning the box around it: upstream traces every such mark through a rotated
  bound context, and turning the upright box instead reported a triangular path at eight degrees as
  14.1 units tall where upstream says 13.0.

  Two differences are **stated rather than reproduced**, both the same upstream defect: a rotated
  `path` mark is measured about the scene *origin* there, and a rotated arc's corner circles are
  measured with their angles turned and their centres left behind. Neither matches what upstream
  draws; this engine measures what it draws, and `SUPPORTED_FEATURES.md` and the sweep's own report
  say so.

- **A text box built from a negative measurement is still a box.** `Bounds.set` swaps a pair that
  arrives the wrong way round, and a negative font size makes both pairs arrive that way — the
  width estimate is `~~(0.8 * length * fontSize)`. A rectangle stored inverted reads as *empty*
  here, and empty is absorbing: it is skipped by a union and unmoved by a translate. So an axis
  whose labels were set at a negative size measured only its ticks, a guide's title contributed
  nothing to the drawing's size, and every chart in the sweep that used one came out short. The
  boxes are ordered now, which was the last of the schema sweep's differences: **587 of 587**.

- **A title oriented `none` is placed by nothing.** It is upstream's fifth orientation and it
  reaches the `default:` branch of `titleLayout`'s switch, which leaves the group at the coordinates
  it already has — its own `encode`, or the origin. The heading then sits at the plotting area's
  corner with its anchor still deciding its alignment, so a centred one reaches back past the left
  edge and the drawing grows to hold it. The subtitle's switch has no default either, so it is drawn
  **on top of** the heading rather than under it. This engine reported the value as an unknown
  orientation and placed the title at the top.

  **API.** `TitleSpec.orient` is nullable, null being `none`; an axis has no such value.

- **An axis reads the two baselines measured against the line height.** `line-top` and
  `line-bottom` are two of upstream's six baseline names — the only two whose offset depends on
  `lineHeight` rather than on the font size alone — and `AxisBuilder` had a private copy of the
  baseline parser that knew four of them. An axis asking for either got `top` instead and measured
  eleven units short. The copy is gone; there is one parser, as there is one for font weights since
  the same drift was found in those.

- **A `zindex` is a number, and any of them raises.** `visit` partitions on `if (item.zindex)` and
  only then sorts by `a.zindex - b.zindex || a.index - b.index`, so a **negative** zindex does not
  sink a mark or an axis below its neighbours — it raises it above all of them and puts it at the
  bottom of the raised ones. Axes were partitioned by sign here, so `zindex: -2` sank; and a
  fractional one was truncated to an integer, so `zindex: 0.5` was read as none at all. The raised
  axes are now ordered among themselves by upstream's own comparator rather than by declaration.

  **API.** `zindex` is a `Double` on the mark, axis, legend and title specs, where it was an `Int`.

- **A legend's `clipHeight` clips the swatch, not the row.** Upstream puts `clip: true` on the
  *symbol* mark and gives the entry group a rectangle of its own — `height: height ? encoder(height)
  : zero`, with `noBound` switched off — so three things follow that this engine had wrong: a label
  longer than the row is still drawn in full, a clipped row is as tall as its **label** rather than
  as tall as the clip, and the symbol contributes nothing at all to the row's measurement, because
  it is bounded against a rectangle whose width is not filled in until the layout runs. A
  `clipHeight` of zero is falsy and clips nothing; a negative one used to cut the whole row away and
  leave the legend as wide as its title.

- **A legend's `columns: 0` means one column per entry, not one column.** Upstream reads the number
  twice and both readings are falsy at zero — the entry's column is `(columns) ? datum.index %
  max(1, columns) : datum.index` — so every entry takes a column of its own and the legend lies in a
  row. Clamping it to one stood the legend on end.

- **`symbolLimit` is a number, not an entry count.** Upstream's test is `limit && values.length >
  limit`, and what it keeps is `values.slice(0, limit - 1)` — JavaScript's `slice`, so a limit of 0.5
  keeps nothing (`-0.5` truncates to `-0`, which is not negative) and a limit of −4 keeps nothing
  either, both leaving a legend of one row reading `…3 entries`. A zero, being falsy, limits nothing
  at all. This read the limit as an integer and ignored anything below one, so the whole legend
  showed. The summary row is also excluded from the anchor every swatch is placed against — `offset`
  is reduced over the surviving items and only then is the row pushed onto them — so a legend limited
  to nothing anchors its one row at its own edge.

- **A legend's anchor is rounded, and a far-edge one is measured against the whole grid.**
  `gridLayout` resolves the anchor — including the `End` adjustment that subtracts the grid's own
  extent — and then does `x = Math.round(x); y = Math.round(y)` before adding each cell's offset. So
  an `offset` of half a unit lands on a whole coordinate, and two legends on the left share the
  *wider* one's left edge rather than lining up on the right, which is what measuring each by its own
  width did here.

- **An axis title is measured where upstream measures it, not where it ends up.** Its box is
  computed while it still sits at the axis's origin and `axisTitleLayout` translates the box
  afterwards — `b.translate(-dx, -dy)` — and the two orderings are the same arithmetic but not the
  same number. A quarter turn's cosine is 6.1e-17 rather than zero, and whether that crumb survives
  depends on the size of the coordinate it lands beside: measured at the origin it is under half an
  ulp and vanishes, measured where the title ends up it is not. A left axis title reached to
  −46.00000000000001 instead of −46, and the legend beside it — anchored at `Math.floor` of that —
  was placed a whole unit further out. Making the rotation *exact* was tried instead and is wrong:
  upstream's crumb is real wherever an encoder places a rotated guide itself, and two trellis
  fixtures depend on it surviving a `Math.ceil`.

- **A title's `dx` and `dy` move its subtitle with it.** Upstream hands `buildSubTitle` the same
  `dx: _('dx'), dy: _('dy')` it hands `buildTitle`, so the pair is nudged together — while an
  `encode.title` block is merged into the heading's mark alone and moves only that. Both were
  probed. The subtitle was staying put, which is not only its own position: the surface is measured
  against what the heading block covers, so a heading nudged to line up with an axis made the whole
  drawing the wrong height.

- **A number a specification writes is data, not an invariant this engine may refuse.** Two values
  took a whole chart down where upstream draws one, both found by the schema sweep. A **negative
  font size** hit a `require(fontSize >= 0)` on `TextStyle` — upstream's `~~(0.8 * length *
  fontSize)` simply comes out negative, so the text reaches backwards from its anchor and the chart
  is drawn. And an axis whose **`maxExtent` is below its `minExtent`** hit a `coerceIn`, where
  upstream's `Math.max(minExtent, Math.min(maxExtent, s))` answers the minimum: two operations in
  that order agree with `coerceIn` wherever the bounds hold and differ by an exception where they
  cross. The same transcription is now in `bin`'s clamp, where the bounds cannot cross today.

  What a negative font size does to a *guide's* layout is not yet exact — four cases in the sweep
  sit a few units apart, in the arithmetic that places an axis title and a legend title.

- **A test compared `Math.pow` results by identity, and CI is not a Mac.** The exponential rate
  assertions pinned `0.9^4` to the last bit, which the JDK only promises to within one ulp — green on
  macOS, two failures on Linux. The values are compared to `1e-12` now; a rate read from the wrong
  place is out by percent, not by `1e-15`.

- **A mark's `clip` is a shape, not a boolean.** `{"path": …}` clips to that path, `{"sphere": …}` to
  a projection's globe, and `{"signal": …}` to whatever the signal says — upstream folds all three
  into one expression and lets its value decide. Each was read here for its *truthiness*, so a clip
  a control had switched off still clipped, and a mark clipped to an outline was clipped to the
  plotting rectangle instead. The path reaches the renderers, which already knew how to clip by one,
  and it is the path's own bounding box that bounds the mark — so a chart sized by its content is
  sized by what the clip left. Two readings were probed rather than reasoned about: a signal
  answering a path *string* still clips to the rectangle, because upstream asks whether the value is
  a function; and a clip that encloses nothing — a `{"sphere"}` naming no projection — clips the
  mark away rather than leaving it whole.

  **API.** `MarkSpec.clip` is a `MarkClip` — `None`, `Rect`, `Signal` or `Shape` — where it was a
  `Boolean`, so a host reading a parsed specification sees what the clip actually says.
- **A clipped mark's bounds are the mark's, cut back once.** `boundClip` intersects `mark.bounds`,
  which is already the union over its items, and this cut each item separately: an item lying wholly
  outside the clip was dropped instead of leaving the window's own edge, so a panel measured to the
  last item *inside* it and came out narrower than the clip that defines it.

- **An unprojected `geopath` draws points, features and geometry collections.** It had a reader of
  its own that understood four geometry types, and the ones it did not understand are the ones a
  column of decoded GeoJSON is most likely to hold: a `Point` is a **circle** of the current
  `pointRadius`, a `MultiPoint` one per coordinate, and a `Feature` or `GeometryCollection` is
  unwrapped rather than skipped. It now walks the geometry with the same reader the projected path
  uses. `pointRadius` is read as well, on both transforms and including the `{"expr": …}` form —
  which d3 evaluates against the **geometry**, not the row.

- **`aggregate`, `joinaggregate` and `pivot` group into the cell their `key` names.** All three
  declare the parameter — `this.cellkey = _.key ? _.key : groupkey(this._dims)` — and all three were
  ignoring it, so a specification naming a key got a different number of cells than upstream, each
  holding different rows. A cell still *reports* group-by values, taken from the first row that
  reached it, which is what makes the parameter more than a renaming: `joinaggregate` writes the
  cell's whole tuple back onto every row in it, group-by values included. `GroupKey` carries the two
  lists separately and `groupTuples`/`groupKey` take the key as a trailing optional parameter, which
  renames the Swift selectors to `GroupKey.init(values:identityValues:)`,
  `groupTuples(input:groupBy:key:)` and `groupKey(datum:groupBy:key:)`.

- **A `window` reads `aggregate_params`, and a missing decay rate is not a rate of zero.** The two
  exponential operations take their rate from that parameter, which `window` declares and nothing
  read — so every windowed exponential ran at a rate of zero. Upstream's own reading of it is
  narrower than it looks: `aggregate_params[i] || null` makes a zero and an absent entry the same
  thing, and that thing leaves the accumulator uninitialised, so the answer is NaN rather than "the
  last value in the group". `exponentialb` has no accumulator of its own at all — it is declared
  `req: ['exponential']` — so it runs at the transform's `exponential` rate and never at the one
  written beside it. `aggregateOver` takes the rate as a trailing optional parameter, which renames
  the Swift selector to `aggregateOver(op:fieldPath:tuples:rate:)`.

- **`bin` reads the `span` it was given.** `span = _.span || (max - min) || Math.abs(min) || 1` is
  what the step is chosen from, and only the second term of that chain was read: a specification
  stating a span — which is how a chart keeps its bins a fixed width while a brush or a filter
  narrows the rows under them — re-binned itself against whatever the data happened to cover. The
  `||` is transcribed rather than paraphrased, so a span of zero is no span and falls through to the
  extent. `BinTransform.binSettings` takes the span as a trailing optional parameter, which renames
  the Swift selector to `binSettings(min:max:maxbins:base:step:steps:divide:minstep:nice:anchor:span:)`.

- **The Deneb corpus agrees with upstream on every template it can compare: 54 of 54.** The sweep
  of specifications other people wrote started at 0, and closing it turned up fourteen root causes,
  each read off upstream's source or off a live view and each fixed where it belongs rather than
  where it showed:

  - **A sort breaks its ties by the order the rows were created in**, not by the order they are in —
    upstream's `stableCompare` resolves a tie by tuple id. A table sorted by one field and then by
    another goes back to the order the rows arrived in, which decides which seat of a parliament
    diagram gets which colour. The ordinals are tracked through a pipeline, since a row here is a
    value and has nothing to write an identity on.
  - **A layout's answer belongs to the row it was computed for**, and a `collect` between the tree
    and the layout moves the rows out from under it. A treemap ordered by size gave every rectangle
    to the wrong category.
  - **`resquarify` reuses the rows an earlier pass chose.** A fitted chart is compiled twice, so its
    second pass re-applies the first pass's tiling at the fitted size rather than tiling afresh.
  - **A treemap `ratio` at or below one is one**, not the default: d3 clamps it, and one asks for
    squares rather than golden rectangles.
  - **A continuous colour scale may be transformed**: `pow`, `sqrt`, `log` and `symlog` interpolate
    their range in their own space, colours included. Refusing them left a choropleth with no colour
    scale at all and three `scale()` calls reported as naming a scale the specification did not
    define.
  - **A scale's `scheme` may be written at the top level**, not only inside `range`.
  - **`reverse` flips an ordinal scale's range**, as it already flipped every other family's.
  - **A value on a repeated domain stop belongs to the segment that starts there** — upstream's
    bisection is a right one. It is what `domainMid` builds whenever the middle lands on an end of
    the data, and a diverging bar chart's baseline sat a quarter of the way across without it.
  - **An axis's string properties may be signals, or whole encoders.** `parseAxis` builds each part
    out of encoders, so `labelAlign`, `labelColor`, `titleColor` and their kin take a signal — or a
    scaled channel — wherever they take a word.
  - **An axis part's line is encoded with one end on its cross axis**, so an `encode` that moves that
    coordinate moves the whole line rather than stretching it across the chart.
  - **A `field` parameter may be an expression.** `linkpath`'s four endpoints are field parameters,
    and a sankey writes scale lookups there; read as strings, every link came out `MNaN,NaN…`.
  - **A centre is where a mark's middle goes**, so its start is half its extent back from it — and an
    area's second boundary is its first plus the extent, not its `y2`. A violin plot writes the
    extent, and every half of it came out a flat line.
  - **A fitted chart draws fresh random numbers for the pass that is drawn**, upstream's generator
    belonging to the view rather than to a render; and the items a mark exposes for another mark to
    read are now built **on demand**, where before every chart paid a second evaluation of every
    channel — which also drew twice as many random numbers as upstream.
  - **A stroke that is not a colour is still a stroke**, which was the first of these to land and is
    what the rest were measured against.

  Two of the corpus's comparisons were measuring the harness rather than the engine, and are fixed
  too: a view that **throws mid-run** leaves a crash snapshot rather than a drawing, and is now
  recorded as a specification there is no reference for — which is what upstream's own network and
  flow-map templates do; and a number the reference happens to hold as a *string* is read as a
  number, upstream coercing when it draws where this engine coerces when it reads.

  Then an audit of each of those causes against upstream's own implementation, which is where a
  fixed bug usually has siblings. Fourteen more, none of which the corpus had reached:

  - **A mark's `sort` orders its items, whatever kind of mark it is** — upstream gives any mark that
    declares one a `SortItems` operator. This applied it to a line and an area, where the vertices
    are the only thing an order can mean, and ignored it everywhere else; and it understood only `x`
    and `y`, so a line sorted by `datum["date"]` was drawn in the order its rows arrived in. A path
    that is neither a channel nor a `datum` reach is now reported rather than treated as a tie.
  - **`dotbin` breaks its ties by creation order** too, which decides which of two equal values is
    stacked nearer the baseline.
  - **`treelinks` finds its rows the way the layouts do**, so a `collect` between the tree and the
    links no longer pairs each edge with whichever rows have since moved into those places.
  - **A band scale's paddings are clamped to `[0, 1]`, all three of them.** Vega's band scale is its
    own rather than d3's: where d3 clamps only the top of `paddingInner` and leaves `paddingOuter`
    alone, this clamps both ends of both, so a padding of 3 is one whole step rather than three.
  - **`rangeStep`** is `{"range": {"step": …}}` written at the top level and is still read; unread,
    a scale that wrote one had no range at all and was not built.
  - **A continuous scale of more than two stops inverts**, which is the forward walk with domain and
    range swapped — a brush or a tooltip over a diverging axis got `NaN`.
  - **A scheme's `extent`** narrows the ramp to a stretch of itself, and `reverse` flips that stretch
    rather than the list of stops. It is not a curiosity: the named range **`diverging` is
    `blueorange` with an extent of `[1, 0]`**, so every chart asking for it was painted the wrong way
    round.
  - **A legend's string properties may be signals, or whole encoders**, part by part, exactly as an
    axis's are — with the one exception upstream builds in: a channel the legend has a *scale* for is
    written from that scale afterwards, so the scale still wins.
  - **A field parameter may be written as `{"field": …}`** in every transform that takes one, which
    is the longhand of a column name; read as a string it became the name `field:amount`, which no
    row has. The `{"expr": …}` spelling is evaluated by the five transforms that meet it in the wild
    and **reported** by the rest, where it would otherwise be a silently empty answer.
  - **An area's second boundary is its first plus the extent** — `y0 = item.y + item.height` — not
    its `y2`, which `adjustSpatial` has already turned into that height.

  And one of them was in the **harness**: the oracle recorded an area's back boundary from `x2`/`y2`,
  which agrees wherever a specification writes the far edge and records a *flat* boundary wherever it
  writes the extent. None of the 199 Vega fixtures writes the extent, so it had never shown; the
  violin plot does, and the reference it produced was a line. Fixed at the source, and the 199
  references are unchanged by it.

  Left deliberately: an unreadable **fill** still paints nothing here, where a browser handed an
  invalid `fill` attribute paints black. The stroke's case was fixed because geometry rides on it —
  a stroke widens a mark's bounds — and nothing rides on the fill but the colour itself. No
  specification in the 2243 compared here writes one.

  **API:** `TransformContext` gains `creationOrder`, `reordered`, `layoutMemory` and `layoutScope`,
  all with defaults, and `vega-dataflow` gains `LayoutMemory` and `TileRowShape`. `ScaleTransform`
  joins `vega-runtime`'s scale package, and `SequentialColorScale` takes one.

- **An item a mark is drawn *from* carries the bounds of what was drawn.** Vega marks share a
  namespace with datasets, so `"from": {"data": "labels"}` names the items the `labels` mark
  produced — and those items are scene items, which have been through the bounder. `item.bounds` is
  a `Bounds` with `x1`, `y1`, `x2` and `y2` on it, and reading it is how a specification places
  something against what a mark *came out* as rather than against what it was told: a box behind a
  label, a dot at the centre of one, a leader line from the edge of one.

  The items this engine exposed carried the encoded channels and the row behind them, and no bounds,
  so `(datum.bounds.x1 + datum.bounds.x2) / 2` was arithmetic on nothing. A parliament diagram that
  lays three hundred seats out as text items and then draws a circle on each put every one of them on
  the origin. It was the largest single disagreement in the Deneb corpus — 1579 differences, three
  quarters of the whole — and it falls to **six**; the corpus total falls from 2165 to **592**.

  Two details came off upstream's own items rather than out of reasoning. The bounds are the item's
  **turned** box, so a label at 45° reports the extent it actually occupies. And a `line`, an `area`
  or a `trail` — one node here, a nested mark with one box there — hands **every** item drawn from it
  that single box.

  What is left on that diagram is six differences from a **tie-break**: upstream's `collect` sorts
  with `stableCompare`, which resolves ties by tuple id — the order the rows were *created* in, not
  the order they are currently in — so a second sort over a re-ordered table breaks its ties
  differently here. Recorded rather than fixed: this engine has no tuple identity to break them with,
  and giving it one is a change to the data model rather than to a sort.

- **A stroke that is not a colour is still a stroke, as far as the measuring goes.** `boundStroke`
  asks whether the item *has* a stroke — `if (item.stroke && item.opacity !== 0 && item.strokeOpacity
  !== 0)` — not whether that stroke is a colour, so upstream measures a mark stroked `"banana"`
  exactly as it measures one stroked `"#ffffff"`, and carries the word through to its scenegraph
  unchanged. An **empty** string is falsy there and is no stroke at all; so is `null`. All three read
  off a live upstream view.

  This engine read an unparseable colour as no paint, said so, and drew the mark without a stroke.
  Under `autosize: "fit"` a stroke-width of difference is not cosmetic: it moves the measured
  overhang, which moves the plotting area, which moves every scale range and every mark in the chart.
  A templated dashboard reaches it by a route nobody designs — `{"name": "strokeColor", "value":
  "'#FFFFFF'"}`, quotes and all, because the author was writing an expression and the tool stored it
  as a value — and six of the sixty-three Deneb templates were out by exactly that. One of them fell
  from 97 differences to 36.

  The colour is **transparent**, because that is what the drawing comes to: a renderer handed a
  colour it cannot read paints nothing with it. The warning naming the colour is still reported, and
  the scenegraph still differs from upstream's in one respect — upstream records the unreadable
  string where this records the transparency it amounts to.

  What is left on that template is its `random()` jitter, which no comparison between two engines can
  settle: upstream's `random()` is `Math.random`.

- **A Voronoi diagram of points that coincide draws the cells upstream draws, instead of taking the
  whole chart down.** One or two distinct points have no triangle at all, and the triangulation
  `Delaunay` builds for that case carries `-1` where a vertex index would be — upstream's own shape,
  `new Int32Array(3).fill(-1)`. Upstream then reads past the front of its coordinate array, gets
  `undefined`, and every circumcentre comes out `NaN`; nothing reads them, because such a cell is
  taken from the clip box instead. Kotlin throws on that read. The compile was caught as a defect in
  this engine — correctly, it was one — and the chart was not drawn at all.

  A scatter plot reaches this whenever its points collapse: a plotting area fitted to nothing, a
  scale whose domain excludes all the data, a table of one row. One of the sixty-three Deneb
  templates does exactly that, its `domainMax` of 10 sitting under data that runs to 90 — upstream
  draws twelve dots at the origin and twelve empty cells, and this engine drew nothing whatever.
  Every template the corpus asks for is now drawn, and it stands at **36 of 56**.

  The corpus report was hiding it, too: it looked for a diagnostic of exactly `ERROR` severity and a
  compile that *threw* reports FATAL, so the loudest failure there is read as a silent refusal. It
  asks for `>= ERROR` now.

- **`autosize: "fit"` fits against the `width` signal, not the `width` property.** Upstream's view
  has no notion of a width property: `parseView` seeds a `width` **signal** from it, `_resizeWidth`
  follows that signal, and `viewSizeLayout` fits against what it currently says. So a chart that
  declares the signal itself — `{"name": "width", "value": 400}`, or an `update` expression — is
  fitted exactly like one that writes `"width": 400`. This engine read the property, which such a
  chart does not have, so the fit had nothing to bite on: the plotting area kept its full width and
  every scale range, axis and mark under it was out by the width of the axes. That is how a chart
  sized by its host is written, the size arriving at run time, and it is how all sixty-three Deneb
  templates are written.

  Two consequences came with it, both read off upstream rather than reasoned about. The fitted size
  **replaces** the declared signal for the pass that is drawn — `view.signal(Width, width, {skip:
  true})` writes it and skips that signal's own update — so everything downstream, a `width / 2`
  signal included, settles against the fitted number; a live view answers 350 for a chart that
  declared 400. And `contains: "padding"` comes off the room left rather than off the pass being
  measured, since `viewSizeLayout` subtracts it from a drawing that has already been made at full
  size. A width a *handler* set is fitted too, the handler deciding how much room there is and the
  view how much of it the plotting area gets.

  **API:** `SignalResolver.session` takes a `viewSize` map — the values the view itself decided,
  which replace a declared signal of the same name rather than being overwritten by it. Kept apart
  from the pinned map, which is a handler's doing and is warned about when it shadows an `update`;
  this is the engine's own answer and there is nothing to warn about. The Obj-C selector changes with
  it, so a Swift caller of that function names one more argument.

  **A host reading the `width` signal of a responsive chart now reads the fitted width.** A
  Vega-Lite `width: "container"` chart is `fit-x`, so a container of 300 publishes 240 and the axis
  has the rest — which is what a live upstream view answers for the same specification. The number
  did not change because the meaning did; it changed because it was wrong.

  The Deneb corpus moves from **3 of 56 to 35**, and the largest remaining cause falls from
  thirty-seven templates to six.

- **Any property of a title may be written as a signal, and whether there is a subtitle is decided
  by the property rather than by the words.** Upstream's `parseTitle` never reads a title's
  properties as values: `addEncoders` turns each of them into an **encoder** on the text mark it
  belongs to, which is why a signal is accepted wherever a word is. This engine read the string ones
  as strings, so `{"signal": …}` parsed to nothing — the heading fell back to black and a
  signal-valued `subtitle` produced no mark at all. That is how a templated dashboard names its
  heading: sixty-one of the sixty-three Deneb templates do it, and their subtitles were missing
  entirely rather than merely unstyled.

  Three rules came out of reading upstream and were checked against it one at a time. A signal goes
  to the **`update`** set however it was written — `addEncode` says so in as many words — so a
  property given as a signal beats a specification's own `enter` block for the same channel and
  loses to its `update`, while a literal property goes to `enter` and loses to both. A subtitle
  exists exactly when the `subtitle` *property* is truthy: a signal reference is an object, so one
  that evaluates to nothing still draws an empty subtitle, where an empty literal draws none and an
  `encode.subtitle` block on its own is not a subtitle at all. And `{"signal": ""}` is left alone,
  since folding an empty expression in would fail the parse and cost the whole chart where upstream
  merely leaves the words unpainted.

  **API:** `TitleSpec` gains `subtitleExpression`, the counterpart of the existing `textExpression`,
  because an empty `subtitle` and a subtitle written as a signal are different drawings and one
  nullable string cannot say which. Added last, so every other component keeps its position.

  The Deneb corpus moves from **0 of 56 to 3**, and the title causes leave the ranked list: what
  remains of the heading is where the subtitle is *placed*, which follows the `autosize: "fit"`
  disagreement still at the top of that list.

### Fixed

- **A `pow` scale with a negative exponent places its ticks.** `transformPow(0)` is `Infinity` at an
  exponent below zero, so a domain starting at zero transforms to a downward one with an infinite
  end. d3's `bimap` orders the transformed ends before normalising and hands the infinite span to
  `normalize` with no finiteness guard, and an ordinary value maps to an end of the range. This
  engine normalised the ends in the order written and refused a non-finite one outright, so every
  tick, label and symbol on the axis was placed at `NaN`. At `domain([0, 95]).range([120, 0])` and
  an exponent of `-4`, upstream's `scale(8)` and `scale(95)` are **0** and only `scale(0)` is `NaN`.
  The ordering was written out twice, in `LinearScale` and `TransformedScale`; it is one `bimap` now.

- **A range of fewer than two stops answers nothing, and an axis over one draws its spine as a
  point.** d3 treats a short *range* and a short *domain* differently: over a range with fewer than
  two stops `scale(x)` is `undefined`, over a domain with fewer than two it is `NaN`, and the two
  take different branches wherever a mark is placed. This engine gave both `NaN`, so a rect on an
  axis over an empty range got a position upstream does not give it. The axis's domain line is
  encoded as `{range: 0}` to `{range: 1}`, both undefined over an empty range, so upstream draws it
  as a point; this engine fell back to zero at the near end and to the size of the plotting area at
  the far one.

- **A gradient legend over a span that is not a number puts its label in the middle.**
  `scaleFraction` returns the constant `0.5` when `!delta || !isFinite(delta)`, and `!delta` holds
  for a `NaN` span as well as a zero one. This engine tested `lo == hi`, which a `NaN` never
  satisfies, so a ramp over a column with no numbers in it placed its one label at `NaN`, and a
  domain reaching an infinity placed its labels at 0.

- **A gradient legend's labels have no length limit unless the specification sets one.** Upstream
  reads `value(spec.labelLimit, config.gradientLabelLimit)` for a gradient and `labelLimit` from
  `config.legend` for a symbol legend. The second defaults to 160; `config.gradientLabelLimit` does
  not exist, so a gradient legend, and a discretizing scale's legend built by the same file, does not
  truncate at all. This engine applied 160 to every kind, and it also ignored an explicit
  `labelLimit` on a gradient legend, because the resolved value was never used.

- **A subtitle does not inherit a limit given to its title's encode.** Both heading texts read
  `limit` from their group, and `encode.title.update.limit` is then laid over the **title** alone.
  This engine gave the subtitle the title's resolved limit, truncating it where upstream does not.

- **A view size written as a word is `NaN`, and one written as `NaN` is zero.** Upstream sizes the
  view with `Math.max(0, w || 0)`, and the falsiness test runs before the coercion: a numeric `NaN`
  is falsey and becomes 0, while `"wide"` is truthy and reaches `Math.max` as `NaN`. An `Infinity`
  is not clamped at all. This engine lost the word before the falsiness could see it, then clamped a
  second time in the reader the scale ranges use and fell back on the declared size. The surface was
  already right — upstream draws the same 8-wide box for a `NaN` width as for a negative one — but
  every scale ranged on the width was not: `[0, 0]` here against upstream's `[0, NaN]`.

- **A position a scale cannot give stays `NaN`, and the mark is still measured where upstream
  measures it.** A continuous scale that answers `NaN` is not the same as a discrete scale that
  lacks a value and answers `undefined`, and `adjustSpatial` takes different branches for the two.
  This engine treated every `NaN` as a miss, which placed rects at `y: 100` where upstream records
  `y: NaN`. Carrying the `NaN` through also meant matching the three ways upstream bounds it: a
  symbol is translated by `item.y || 0` and so measured **at the origin**; a rect puts each corner
  through `||` in turn, so `y: NaN, height: 40` keeps its full 40 anchored at zero while `y: NaN,
  y2: 100` flattens to nothing; and a line or area reads its points as `item.y || 0`, so the path
  runs along zero rather than breaking — only `defined` breaks a series.

- **A scale's `base`, `exponent` and `constant` are coerced, not validated.** They reach d3 through
  setters that are `+_`, so a word becomes `NaN` and stays on the scale. This engine discarded the
  `NaN` and used the default, drawing a chart upstream cannot draw. A `NaN` exponent on a `pow` scale
  or constant on a `symlog` scale makes every mapped value `NaN`. A `NaN` base on a `log` scale leaves
  the mapping alone — d3 normalises `log(x)` — and produces **no ticks at all**. For a scale with a
  colour range the old behaviour is kept on purpose: upstream throws from inside d3-interpolate there
  and every mark comes out with a null fill, so there is nothing to match.

- **An angle that is not a number turns a mark by `NaN`, and the mark adds nothing to the chart's
  size.** Upstream guards a rotation on the raw value's truthiness and multiplies after: `""` is
  falsey and not rotated, `"0"` is truthy and rotated by zero, and `"sideways"` is truthy and rotated
  by `NaN`. The box that produces fails every comparison in `Bounds.union`, so the mark is left
  **cleared** and does not widen the surface. This engine discarded the `NaN` and measured the mark
  unrotated. It applies to an axis's `labelAngle` and to the `angle` channel of a text, symbol, arc
  and path; an image has no rotation upstream and is unchanged. Two related fixes: `RectD.union` had
  two `isEmpty` shortcuts upstream does not, which let a `NaN`-cornered box through whole, and a text
  mark's anchor is now placed at `NaN` rather than left unrotated, as upstream's renderer draws it.

- **A band scale's padding that is not a number, or a band space below one, is divided by as
  upstream divides.** Vega's band scale computes `space = count - paddingInner + paddingOuter * 2`,
  uses it when it is above zero, and divides the range by `space || 1`. This engine wrote the pair as
  `maxOf(1.0, space)`, which differs from both guards. A single band with `paddingInner: 0.5` has a
  space of 0.5, and upstream divides a 200-wide range by it to reach a step of 400 and a band filling
  the range; this engine drew it at half width, centred. A padding given as a word is `NaN` through
  the setter's clamp, so upstream's step becomes the whole range and every position is `NaN`, where
  this engine used the default padding and drew an ordinary chart. `align: null` still differs: it
  is 0 upstream and 0.5 here.

- **An axis over a reversed domain formats its labels with the right precision.** Given a reversed
  span, `tickIncrement` answers `NaN` and `tickStep` answers the negative step, and upstream's
  `tickFormat` takes its precision from `tickStep`. This engine used the first at eight call sites,
  so `,f` kept d3's default of six decimals and an axis whose `domainMax` sits below its minimum read
  `−20.000000`. The call sites are the continuous scales' tick formats, the axis labeller, legend
  threshold captions, `GuideFormat`, `TimeTicks` and the slider step in `SignalInput`. Both the
  step and its magnitude matter: a step of −0.02 needs the magnitude to read `−0.02` rather than `0`.

- **A domain bound a signal leaves `null` is no bound, and one it cannot read is `NaN`.**
  `configureDomain` writes `domainMin`, `domainMax` and `domainMid` only when they are `!= null`, and
  d3 coerces what it writes with `+`. This engine read the override as a number, so an unmoved
  control's `null` became **0** and pulled the domain's end to zero, which is the state a templated
  chart starts in. A word was discarded and the data's own end kept, where upstream puts the `NaN` in
  the domain and the axis draws no ticks.

- **A legend's kind is chosen by falsiness, and the word it was given is said out loud.**
  `spec.type || (isContinuous(scale) ? 'gradient' : 'symbol')` — so absent, `null` and `""` infer the
  kind from the scale while any other value present decides, and only `gradient` means gradient. This
  engine failed to parse an unrecognised word and inferred, so `"type": "nonsense"` drew a gradient
  where upstream draws symbols. Upstream also keeps the word verbatim for the accessibility
  description — `Nonsense legend for fill color …` — which `LegendSpec.typeName` now holds beside the
  enum. Adds `LegendSpec.typeName` and `VegaValue.isTruthy` (**4929** exported symbols, two more);
  `JsSemantics.truthy` delegates to the latter so one rule has two callers.

- **A guide's orientation may be computed.** *(Adds three model properties; see below.)*
  `{"signal": …}` is legal on every guide property, and
  the enum-valued ones refused it: an object stringifies to `[object Object]`, which parses as no
  orientation, so a legend fell back to its default corner with a spurious diagnostic and an **axis
  was dropped entirely** — 210 wide where upstream draws 241. An axis's `orient`, a legend's `orient`
  and a legend's `direction` now resolve, and a computed property is no longer reported as a
  misspelled one.

  Three properties are added to carry the expression until it resolves — `AxisSpec.orientExpression`,
  `LegendSpec.orientExpression` and `LegendSpec.directionExpression` — alongside the
  `titleExpression` and `formatExpression` that were already there for the same reason. **4927
  exported symbols**, three more than before. Additive in Kotlin, where each has a default; a Swift
  caller that constructs an `AxisSpec` or `LegendSpec` through the generated initialiser sees the
  label list grow, which is the same shape of change as any previous property on those two.

- **A background a signal paints.** `background` is the third of the five top-level properties
  `collectSignals` turns into a built-in signal, so both `"background": {"signal": "bg"}` and a
  specification declaring a signal *named* `background` set the surface colour — the property is only
  a seed. This engine read the property alone, which meant `world-map`, whose background is a signal
  bound to a colour picker, painted nothing. The reference recorded no background at all until now;
  71 fixtures declare one and none had been compared.

- **A stroke width that is present is coerced, and only an absent one takes the default.**
  `boundStroke` reads `item.strokeWidth != null ? +item.strokeWidth : 1`, so `""` measures a mark at
  **0** and `"wide"` at **NaN** — which drops it out of the surface — while this engine read the
  channel and sent every non-number to the default 1. `strokeMiterLimit` takes the same rule from the
  same two lines. Upstream's bounds for a symbol of size 200: 14.142 wide with `""`, 18.142 with
  `true` or no width at all, NaN with `"wide"`.

- **A fill that is not a colour is still a fill.** Upstream puts whatever the encode produced on the
  item, so `fill: 0.28` reaches the scene and the SVG as it stands; this engine parsed it, found no
  colour, and recorded that the mark had no fill — which is not the same as having one that paints
  nothing, and `MarkEncoder` already kept them apart for `stroke`. Nothing visible changes: an
  unparseable presentation attribute resolves to the *inherited* value, and vega's root group is
  `<g fill="none">`, so both paint nothing. An empty value is kept too for a fill and still refused
  for a stroke, where `boundStroke`'s falsiness test means an empty one must not widen the mark.

- **A mark that cannot be placed no longer erases the surface.** Upstream bounds a segment with
  `x1 = item.x || 0` — a `NaN` is falsey, so the first corner anchors at the origin — keeps the
  second corner's `NaN` via `!= null`, and then loses it in `Bounds.union`, which is four bare
  comparisons a `NaN` fails. This engine used `min`/`max` at both sites, which propagate, so a single
  unplaceable mark turned the whole surface into `NaN`. A guide over a scale with an empty range is
  full of them: upstream draws it 272 by 152, the same as with a working range.

- **A range too short to interpolate is still a range.** d3 pairs a scale's domain against its range
  over `min(domain.length, range.length)` entries, so `[]` and `[5]` build a scale that answers
  `undefined` rather than refusing to exist, and `[0, 50, 100]` over `[0, 100]` pairs the first two —
  `scale(50)` is 25. This engine refused the range twice, once in `ScaleResolver` and once in a
  `LinearScale` `require` left behind when the matching domain rule was fixed, and a refused scale
  takes the axis and every encoding naming it down with it.

- **An empty subtitle takes no room, and an empty title still takes its own.** `titleLayout` unions
  the subtitle's bounds into the heading only `if (subtitle && subtitle.text)`, and unions the
  title's unconditionally — so the title's row is reserved on declaration and the subtitle's on
  content. This engine reserved both on declaration, making a heading with a computed-but-unanswered
  subtitle 112 tall where upstream draws 97. The subtitle's scene item is unaffected: whether it
  exists is the property's decision, which was already right.

- **A title a signal does not supply is not the word `null`.** A guide's `title` may be computed, and
  the result was read with the same function that *says* a value — `String(null)` is the four-letter
  word — so a chart whose title comes from an unanswered control drew `null` across the top of a
  legend, along an axis, and over the chart. A screen reader said it out loud, because a caption is
  built from the same text: `X-axis titled 'null' for a discrete scale with 2 values: a, b`.

  A declared title that resolves to nothing is an **empty** title, not an absent one: it still has
  an item and still reserves its row, so the answer is the empty string. Returning null instead
  deleted the title mark and took fifteen pixels of surface with it.

  The mark comparison could not see any of this — it walks the reference's own channels, so a word
  this side invents was compared against nothing. `text` is one-sided-checked now, as paint and the
  stroke caps already were.

- **A format specifier nobody gave is not an empty one.** `formatSpan` opens
  `specifier = formatSpecifier(specifier == null ? ',f' : specifier)` — a *loose* null check — so an
  absent specifier means comma-grouped fixed and an empty string does not: a linear axis over
  `[0, 1]` at three ticks reads `0.0`, `0.5`, `1.0` for the first and `0`, `0.5`, `1` for the second.
  A `"format": {"signal": …}` whose signal held null was resolved with `String(value)`, producing the
  word `null`, which is not a format — so the labels fell back to the empty specifier's reading and
  lost a decimal place. A chart whose format comes from a granularity control is in that state until
  the control is answered. Fixed at both sites that resolve one — the axis, and the legend, which
  substitutes it once into a resolved copy of itself. A third apparent site in `discreteDateLabeller`
  resolved the same expression a second time and could only ever answer what the first had; it is
  removed.

- **A scale with no range keeps the range d3 gives it**, rather than being refused. `configureRange`
  only calls `scale.range(…)` when there is a range to set, so a scale that declares none keeps d3's
  own default — `[0, 1]` for every continuous, discretizing and banded type, and `[]` for `ordinal`.
  This engine answered `Scale 'c' has no range` and refused the scale, which took every encoding that
  named it with it.

  The common way in is a colour scheme that evaporates. `configureRange` opens its scheme branch with
  a bare `else if (_.scheme)` — a truthiness test on the resolved value — so
  `{"scheme": {"signal": "theme"}}` whose signal holds `null` or `""` leaves the scale with no range
  at all rather than with a failed lookup, and a palette picker whose signal has not been answered
  yet is exactly that. A *literal* falsey scheme is not the same case: `parseScaleRange` matches it
  against no branch and upstream refuses the specification outright.

- **A plotting area is never negative and never NaN, whatever arrived at it.** A `width` signal
  that resolved negative was used as it stands: the band scale ranged on `"width"` divided up a
  negative range, and the signal sweep's `-100` case drew a surface 207 across where upstream draws
  18. A signal reading `width / 2` read the negative half with it. Upstream's `layoutGroup` opens `width = Math.max(0, group.width || 0)` and
  `viewSizeLayout` repeats it and hands the result to `resizeView`, which writes the clamped number
  **back into the signal** before rerunning the dataflow — so the signal itself reads 0 and
  everything downstream of it does too.

  Both halves of that expression are separate tests. The clamp takes a negative size; `|| 0` takes a
  `NaN` one, since `Math.max(0, NaN)` is `NaN`. This engine had the clamp on the *seeded* size only,
  so a size declared as an ordinary property was already right and the same size arriving through a
  signal was not.

- **A chart's size may be written as a signal reference, and that is an expression rather than a
  seed.** `"width": {"signal": "w"}` did not set the width to anything at all: the parser read the
  property with `optionalNumber`, an object is not a number, and the chart was left with no width —
  warning that `'width' must be a number` about a form upstream accepts silently. A chart with a
  responsive width rendered at its padding and nothing else, and every scale ranged on `"width"`
  came out `[0, 0]` with it.

  Upstream's `collectSignals` passes five top-level properties — `background`, `autosize`,
  `padding`, `width` and `height` — through `signalObject`, which is
  `value && value.signal ? {name, update: value.signal} : {name, value}`, so the reference makes the
  **built-in signal derived**. `width` and `height` are carried through here, because their readers
  already take the live signal rather than the parsed property; the other three still read the
  literal and would publish a signal nothing consults.

  The merge comes with it. A specification may name the same signal itself, and upstream folds the
  two with `extend(pre[s.name], s)` — the declaration is copied *onto* the built-in, so one carrying
  `update` overwrites the reference and one carrying only `value` leaves the reference standing and
  contributes an initial value the first pulse throws away.

- **A guide's `formatType` reaches further than its own labels, and a header's `labelExpr` comes
  from the theme too.** `getFormatMixins` reads the *guide's* pair for anything that is not a plain
  string definition — `getGuide(fieldDef)` — so an `axis` block settles two rules for the whole
  channel.

  `addLineBreaksToTooltip` uses the array-aware form only for a discrete field with no time unit and
  `!getFormatMixins(channelDef).format && !getFormatMixins(channelDef).formatType`. This checked the
  format and not the type, and read a category out as a joined list where upstream reads a word.

  `isFieldOrDatumDefForTimeFormat` is
  `formatType === 'time' || (!formatType && isTemporalFieldDef(fieldOrDatumDef))`, and it decides
  **both** whether a column is parsed into dates and whether it is spoken as one. A temporal field
  whose axis says `number` is therefore not parsed at all: upstream emits the source rows untouched,
  with no formula and no dataset derived from one, and leaves a time scale standing over raw strings.
  The same predicate now governs both sites here, where each had its own half of it.

  And `assembleLabelTitle` asks `getHeaderProperties([…, 'labelExpr'], facetFieldDef.header, config, channel)`
  — the header block and then the theme. Read from the header alone, a `config.header.labelExpr` was
  dropped and a theme that captions every cell of every trellis captioned none of them.

  `a-heading-a-theme-wrote-itself` is new. The format-type rules are held by `GuideFormatTypeTest`
  rather than by a fixture, and deliberately: every chart they need is degenerate — a number format
  over a category, a time scale over unparsed text — and upstream's rendering of those lays out eight
  pixels differently from this runtime's. That difference is real, unexplained, and **not** what these
  rules are about; a fixture carrying it would fail the scene comparison for an unrelated reason. Four
  mutants, all killed.

  **This closes the string sweep: 27489 of 27513, and nothing differs.**


- **Three places can say a mark links somewhere, and this read one.**
  `cursor(markDef, encoding, config)` asks
  `encoding.href || markDef.href || getMarkPropOrConfig('href', markDef, config)`, so a theme giving
  every bar the same link makes every bar clickable. This read only the channel, so a themed link
  drew no pointer and the reader had nothing to tell them the mark could be followed.

  Both guards run through the chain too —
  `const specifiedCursor = getMarkPropOrConfig('cursor', markDef, config); if (specifiedCursor === undefined) { … }`
  — so a `cursor` a *theme* settles suppresses the pointer exactly as one on the mark does.

  Three fixtures, because a configuration is chart-level and the cases contradict: a themed link, a
  chart with no link at all that must have no cursor, and a theme that settles both. Four mutants,
  all killed; two of them needed the third fixture, a mark-stated cursor being unable to tell a
  chain-wide guard from a mark-only one.

- **A parse climbs in the order `MoveParseUp` climbs it, and the branches are numbered in that
  order.** Two things decide the shape it leaves behind. The node depths are measured *once*, before
  anything moves, so a node is visited at the depth it had then — a parse that has already climbed
  is visited again from wherever it now is. And the children are walked *as they stand*: a swap
  empties that list and fills it with the parse's own children, and the iterator carries on at the
  next index, into what the swap just put there — so a parse among them climbs in the same pass and
  the branch below it is appended after every other branch. It reads like an accident and it is one,
  but the dataset numbering follows the order the branches end up in. Written as a recursion that
  settles each level before the one above it, this compiler numbered such a chart's tables in an
  order no mark expected: the box plot read the density's table and the density the box plot's. One
  specification in the wild corpus lays a box plot of instants beside one of numbers that way —
  **the wild corpus now agrees with upstream on all 1981 of its specifications.**
- **A summary of the continuous axis is of that axis's kind.** `getCompositeMarkTooltip` types every
  entry of a composite mark's tooltip from the axis it summarises — `type:
  continuousAxisChannelDef.type` — so a box plot of instants reads its quartiles back as dates and a
  whisker of instants reads its ends as dates. Written as quantities, the tooltip showed five epoch
  integers; and because what the encoding says a column is decides how it is parsed, nothing asked
  for the summary to be read as a date at all, so the box was drawn and compared as numbers too. One
  specification in the wild corpus box-plots an instant.
- **A column a transform wrote is read back as what the encoding says, unless the transform already
  said the same thing.** `parseTransformArray` records what each transform claims it wrote — a
  *number* for a `bin`, an `aggregate`, a `window` and a `joinaggregate`, a *date* for a time unit,
  and an opaque `derived` for the rest — and `makeWithAncestors` drops the implicit parse only where
  the two agree, where nothing is claimed about the value, or where all that was wanted was to
  flatten a path. This compiler dropped it whenever any transform wrote the column, so a box plot of
  an instant lost the step that reads its own summary back as a date: the quartiles came out of the
  aggregate as milliseconds and were drawn, labelled and compared as numbers, with a time axis
  measuring a span of epoch integers. One specification in the wild corpus box-plots an instant.
- **The identifier below an aggregate belongs to the model that wrote the aggregate.**
  `parseTransformArray` runs once per model and asks `requiresSelectionId(model)` of that model —
  for a layer, `forEachSelection` over its own components and its members'. A transform written on a
  layer is that layer's however many members carry a copy of it, so the aggregate is one node and
  the identifier below it is one node too. This compiler asked each member instead: in a layer that
  aggregates once and whose first member declares a selection, the member that declared none got a
  chain of its own — identical to its neighbour's but for the missing identifier, and so unable to
  fold with it. The table was computed twice, and a domain sorted by an aggregate read the union of
  both copies rather than the one table. The identifier after an aggregate an *encoding* asks for is
  still the view's own, that aggregate being the unit's. One specification in the wild corpus
  aggregates once per plot and picks in one member of each.
- **Two identical sibling bucketings of an instant fold the way two aggregates do.** The same pair of
  optimizers reaches them and they keep opposite ends: `MergeTimeUnits` runs first in each round and
  keeps the *last* of what is already sibling when it runs — `timeUnitChildren.pop()` — where
  `MergeIdenticalNodes`, which hashes the node as `TimeUnit ${hash(this.timeUnits)}`, keeps the
  *first* and reaches a pair that only becomes sibling because the steps above them folded, in that
  same pass. This compiler gave a time unit no identity and left every such fold a round later, so a
  chart whose layers all bucket one column had its branches numbered backwards and every mark read
  its neighbour's dataset. One specification in the wild corpus buckets an instant in sixteen layers.
- **A transform climbs above a grid's partition only as far as the fork below it.** `moveFacetDown`
  walks the partition down one node at a time and stops where the flow forks, so what climbs past it
  is what the models *at or above the cell* wrote — one chain, no fork in it. A layer **inside** the
  cell wrote its transforms below that fork, and they stay there, computed once per cell. This
  compiler asked instead whether the transform belonged to the view carrying a copy of it; a
  member's copy of its own layer's step is that layer's, so it counted as the grid's and was written
  above the cut — where the chain is built from one view of the cell and knows nothing of it, so it
  was written nowhere at all. A layer that filters itself down to one series had that filter dropped,
  and every mark in the cell drew every row. One specification in the wild corpus layers a filtered
  line inside a gridded cell.
- **An expression in a theme is a signal, and a theme's parameters are the document's signals.**
  `initConfig` rewrites `{"expr": …}` as `{"signal": …}` once, as the configuration is read, so
  everything downstream sees a signal; `stripAndRedirectConfig` then moves `config.params` to
  `config.signals`, Vega having no `config.params`. This compiler left both as written, and a
  document that names a colour or a typeface once and reads it from the theme got three things
  wrong: the expressions reached the renderer as *values* that happened to be objects, so a font was
  named after an object and a colour was not a colour; the parameters reached it under a name Vega
  has never heard of, so nothing those expressions named existed at all; and a label property
  carrying a signal stayed on the axis, where Vega does not read it — the thirteen in
  `CONDITIONAL_AXIS_PROP_INDEX` are painted per label, so a signal among them belongs in the axis's
  own `encode` block. A signal is a **reference** wherever a value is read, too, and wrapped in one
  it said nothing. One specification in the wild corpus themes itself that way.
- **Two identical sibling aggregates fold into whichever end the optimizer that reaches them first
  keeps.** `MergeAggregates` runs first in each round and keeps the *last* of the aggregates that
  are already siblings when it runs — `mergeableAggs.pop()`. `MergeIdenticalNodes` runs later in the
  same round, hashes every node by what it emits, aggregates included, and keeps the *first* —
  `nodes.shift()`; it works top-down and descends straight into a node it has just merged, so a pair
  of aggregates that only *becomes* siblings because the steps above them folded is folded by it, in
  the same pass. This compiler gave an aggregate no identity at all and left every such fold to its
  own `MergeAggregates` a round later, so the branches came out reversed and each mark read its
  neighbour's dataset. Which of the two applies depends in turn on the identifier a selection needs:
  `parseData` writes one in every model's pipeline, so the chart's sits above the fork from the
  start and the views' copies are taken out again. Written once per view here, they were one node
  only when the fold reached them, which is a round too late. Six specifications in the wild corpus
  fold an aggregate that way.
- **A bucketing that says neither how many buckets nor how wide gets the default count.**
  `normalizeBin` has three arms and this compiler read two: `bin: true` and the empty object. A
  stated bucketing that says something *else* — an `anchor`, a `base` — was left without a count, so
  nothing cut the column into ten. The count is spelled into the name the bucketing writes, so the
  column the mark read, `bin_anchor_0_5_v`, was not the one the data flow had written under
  `bin_anchor_0_5_maxbins_10_v`: every mark, every axis and the scale's own `bins` named a column
  that did not exist, and the chart drew nothing. `!bin.maxbins && !bin.step` is their truthiness, so
  a bucketing asking for zero buckets is asking for the default; the default is the channel's — six
  for a colour or a facet, ten elsewhere — and a bucketing written as a `transform` has no channel to
  ask, so it is always ten. One specification in the wild corpus anchors its buckets that way.
- **A grid that belongs to a plot is answered by that plot, not by the chart above it.** Two
  questions were asked of the chart. *Which axes stand in a band beside the grid*:
  `parseGuideResolve` is asked of the model the grid belongs to, and a facet's cells share their
  positions whatever the plots beside it do about theirs. Asked of the chart — a concatenation
  resolving `x` and `y` independently by default — every position axis of a faceted plot looked like
  a cell's own, so the grid counted no cells and its `facet_domain_row` and `facet_domain_column`
  sequences went unwritten; the bands were still drawn, from `assembleFacetMarks`, which does ask
  the plot's own resolve, and they read a dataset nothing had written. Vega refuses a chart that
  names a dataset it was never given, so it did not render at all. *Which grid a selection's view is
  a cell of*: `unitName(model, {escape: false})` writes the cell's name and the values that cell
  holds, and named with the bare cell name a faceted plot that opened with a brush had that brush
  belong to no cell. One specification in the wild corpus grids a plot of a concatenation.
- **A brush is drawn around the marks of the model that assembles it, once per unit that carries
  the selection.** A unit inside a layer does not wrap its own marks: `assembleLayerSelectionMarks`
  wraps for it, around everything that layer assembled, and only for the children that are *units* —
  a layer inside a layer has wrapped its own already. So a brush declared in the inner layer of
  `layer[layer[a, b], c]` is drawn around `a` and `b` and **under** `c`. This compiler wrapped the
  whole plot whatever declared the brush, so a layer drawn over a brushed one came out beneath the
  brush: a rule that should cross the highlighted region was covered by it. A selection declared
  *above* the composition is owned by no view and pushed into every unit below it, so one such
  declaration over a layer of two draws the brush twice, each wrap around its own unit's model and
  each hidden unless the store's row came from that unit — upstream's own reading, and what upstream
  emits. One specification in the wild corpus layers a rule over a brushed pair, in five plots.
- **A binding declared above a composition drives every plot in it.** `scaleBindings.parse` runs
  once per unit, and a parameter written at the top of a chart is pushed into every unit below it:
  every plot's position scale carries the extent, reads it back as `domainRaw`, and is clipped by
  `scaleClip`, so a pan moves the whole dashboard at once. The top-level signals are assembled the
  same way, `topLevelSignals` appending per unit because "no single selCmpt has a global view". This
  compiler answered for the first plot alone — one plot panned while the rest stood still, their
  marks unclipped and spilling past their own edges, and a field only another plot is scaled by had
  no signal at the top to be dragged by at all. One specification in the wild corpus binds a
  nine-plot dashboard that way.
- **A wrapped grid's heading is named where any grid's is.** `parseFacetHeaders` settles the heading
  once for every facet channel: the `header` block's own `title`, then the definition's, then the
  column's derived name — and only then if the theme has not emptied it, `includeDefault` being what
  `config.header.title` decides and nothing more. `assembleHeaderMarks` then asks whether there *is*
  a heading, and `""` is not one. The crossed form, `row` and `column`, read it that way; the wrapped
  form read only the derived name, so a trellis took no heading from its own `header`, ignored a
  document that said `{"header": {"title": null}}` to caption none of its grids, and drew a band of
  blank space over a grid that wrote `"title": ""` to ask for no heading at all, with every cell
  pushed down by it. One specification in the wild corpus asks for none that way.
- **A view lifted into a cell keeps everything it said but the facet itself.** `mapFacetedUnit`
  moves the unit down into the cell as the unit it was; only the facet channels are taken out of its
  encoding. This compiler rebuilt the cell's specification property by property and left two of them
  behind. Its **parameters**: a selection declared inside a grid then belonged to no view, and
  `interactiveFlag` — which writes `interactive: false` on a mark whose view declared none, so a
  click there falls through to the view that did — found every mark in the cell claiming it, so
  whichever was drawn last swallowed the click. And its **projection**: a map drawn in a cell was
  put on the page by whatever the chart above it said rather than by what the cell said itself, so
  naming a projection inside a grid did nothing. One specification in the wild corpus declares a
  selection in a layer inside a grid.
- **Two members share a projection when they agree on what it is, not on where it was put.**
  `mergeIfNoConflict` walks `PROJECTION_PROPERTIES` and no other, and that list is what a projection
  *is* — its kind, its centre, its rotation — not `scale` and `translate`, which are where the map
  was placed on the page. Two layers of one map that state the same kind and place it differently
  are one projection, and the first of them settles the placing. Compared over the whole
  specification instead, such layers were two projections: each was written out, each mark read its
  own, and the outlines drawn over a map were placed by a projection the map underneath knew nothing
  about — two readings of one country at two sizes, one on top of the other. Two specifications in
  the wild corpus layer a map that way, and agreement with upstream goes from 1963 to 1965 of 1981.

- **A table already standing is found rather than made, and a name is what finds it.**
  `findSource` decides what makes two mentions the same table, and it is not that they were written
  the same way: a dataset given a `name` is that name's, so a view that says `{"name": "places"}`
  and nothing else reads the table another view declared under that name. Two names are two tables
  whatever else they say, and the `feature` or `mesh` a format picks out is part of the address —
  two views reading different layers of one topology read different tables. This compiler keyed a
  table by the value as written, so each mention stood up a root of its own: the table was fetched
  again per mention, and every table derived from it was numbered around the copies. Two
  specifications in the wild corpus name a table once and draw from it three times; both need one
  further fix to agree, so the count is unchanged.

- **A binding to the scales binds only what can be panned.**
  `scaleBindings.parse` keeps a projection only where its scale has a continuous domain — there is
  no halfway between two categories to drag to — and only what it keeps publishes a signal at the
  top of the chart or pushes one outward. This compiler bound every projected channel, so a chart of
  several views that bound a categorical axis declared a signal at the top that nothing ever wrote
  and pushed the view's own out to meet it: the view's own value was discarded on every pan and the
  axis it belonged to never moved. Three specifications in the wild corpus bind a categorical axis
  that way, and agreement with upstream goes from 1960 to 1963 of 1981.

- **A plot's grid is a grid: its cell is the unit, and what a unit carries is carried there.**
  `assembleUnitSelectionSignals` runs on the unit model, and inside a grid the unit is the cell: the
  marks a selection watches are drawn there, the scales it reads are the cell's, and the `facet`
  signal beside it says which cell the pointer is in. The cell's own name carries that too —
  `unitName` of a cell is its name *and the value it holds* — so that a pick made in one cell is told
  from the same pick made in another. This compiler wrote a gridded plot's machinery on the plot's
  group: one set of signals watched every cell at once, the pointer over any of them wrote the same
  tuple, and nothing said which cell it came from. Three more things were the chart's where they
  should have been the plot's — the name of the partition a cell scale measures, the columns the
  cells count for themselves, and the cell's own size signals. And what the cells count now comes
  first in the partition's aggregate, `assembleFacet` starting from `getCardinalityAggregateForChild`
  and pushing the sort's own onto it. Three specifications in the wild corpus grid a plot and select
  inside it; each needs one further fix to agree, so the count is unchanged.

- **`columns` belongs to the level that wrote the facet, which may be a plot rather than the chart.**
  A wrapped grid has no direction of its own, so the number of cells to put in a row is written
  beside the facet and `getFacetMappingAndLayout` lifts it from there onto the layout — along with
  the `bounds` and `center` written beside it. A plot of a concatenation that grids its cell writes
  all of them in the same place. This compiler read them off the chart's specification alone, so a
  wrapped grid written on a plot found nothing to wrap at and laid its cells out in one long row, as
  wide as the data happened to be and however narrow the plot beside it. `columns` is also written
  last now, after the properties the specification stated, which is where upstream spreads it. Two
  specifications in the wild corpus wrap a grid inside a plot; each needs further fixes to agree, so
  the count is unchanged.

- **A `resolve` on a plot that grids its cell speaks about the cells.**
  Every model carries its own `resolve` and each speaks about its own children, and a plot of a
  concatenation that lays out a grid has the *cell* between it and the layers. A channel it resolves
  independently is therefore scaled per cell: the scale is named for the cell, built inside the cell
  group where the rows it measures are, and its axis is drawn in the cell rather than in a band
  beside the grid — a band of labels cannot stand for several different extents. The band then has
  neither a caption nor an axis, and `assembleHeaderGroup` writes one only `if (title || hasAxes)`,
  so it disappears with the axis that was its only content. This compiler asked the chart's
  `resolve` for all of it, which speaks about the plots beside each other and not the cells within
  one: such a plot came out with a single shared scale, one band of labels standing for extents that
  differ cell by cell, and the scale itself written beside the grid where nothing measures a cell's
  rows. Five specifications in the wild corpus grid a plot of a concatenation; each needs further
  fixes to agree, so the count is unchanged.

- **A channel whose children disagree is forced apart at the level that found the disagreement.**
  `parseNonUnitScaleCore` runs per model, bottom-up: a model whose children disagree marks the
  channel independent and offers nothing upward, so the level above has nothing to merge from it and
  goes on merging the children that did agree. Two layers inside one plot of a concatenation are
  where it tells — a colour ramp over counts beside a pair of named colours cannot be one scale, the
  layer model says so, and each layer keeps `concat_0_layer_0_color`, while the other plot's colour
  is still the chart's own. Asked of the whole chart at once and answered with the plot, such a chart
  came out with one colour scale for the plot: two layers measuring different things drawn from a
  scale that is neither, and a key beside them explaining a scale nothing is drawn with. A scale is
  placed where it is named, so a level's own now stands before one named for something inside it —
  `assembleScales` writes a model's own components and only then recurses. Five specifications in
  the wild corpus layer scales that cannot merge, and agreement with upstream goes from 1955 to 1960
  of 1981.

- **A join names its table before a child of the chart names one.**
  `parseData` parses a model's transforms where it stands — `parseTransformArray` runs on the
  model's own list and `LookupNode.make` gives the joined table a root of its own there — and only
  then descends into the children. So a join written on the chart names its table before a layer
  that brought rows of its own names that. This compiler registered the table as the transform was
  *translated*, which happens while a view's chain is being built, so the table was numbered behind
  whatever the first view had already claimed, and every reader of it named a different table than
  upstream's: the marks drawn from it and the projection fitted to it. Two specifications in the
  wild corpus join a table and then layer a map that brings its own, and agreement with upstream
  goes from 1953 to 1955 of 1981.

- **A caption anchored to one end of its band is aligned to that end, angle or no angle.**
  `defaultHeaderGuideAlign` asks the anchor first and asks it whether or not an angle was stated;
  the angle settles only an unanchored caption, and the baseline is the angle's alone. This compiler
  asked both inside a test for the angle, so a header that anchored its captions and left them flat
  got no alignment and its names came out centred. And `assembleLabelTitle` is the same function
  wherever the caption is drawn, so a *wrapped* grid's cell caption faces the way a band's does —
  this compiler asked nothing at all there. One specification in the wild corpus is a wrapped trellis
  that anchors its cell names to the start and hangs them below each cell, and agreement with
  upstream goes from 1952 to 1953 of 1981.

- **A model that is renamed still owns what it owned.**
  A transform belongs to the model it was written on, and a grid's own stand above the partition
  whatever the cell below is called — but a cell is *renamed* as it is built, `layer_1` becoming
  `child_layer_1`, and a transform the view's own expansion wrote was still credited to the name it
  had before. The renamed view then did not recognise its own step as its own and left it to an
  ancestor that had never heard of it, so it was written nowhere at all. An error bar inside a grid
  is where it tells: its bounds are two `calculate`s written once above the parts it expands into,
  and without them the layer filtered on columns no step computes — which is every row, so no
  interval was drawn. Only a view with a name of its own is renamed this way: a chart written with
  the `column` shorthand is one view and the chart at once, and its transforms are the grid's. Four
  specifications in the wild corpus draw their error bars inside a grid, and agreement with upstream
  goes from 1948 to 1952 of 1981.

- **A facet channel is none of the composite mark's own.**
  Upstream normalises a grid into the operator form before a composite mark is reached at all, so
  the cell it hands the mark has no `row` or `column` in its encoding and there is nothing there to
  carry. This compiler folds the operator form the other way, and the channel was then carried like
  any other: the grid's column was named in the tooltip, where upstream names only what the mark
  itself draws — a reader hovering an interval was told which cell they were in — and it was grouped
  by, where `moveFacetDown` adds the grid's own columns to a summary as the partition walks down
  past it and so adds them to the copy beside the grid and not to the copy inside each cell. Written
  into the transform, both copies carried them: the cell's summary grouped by a column it cannot
  vary, and the two layers' summaries were no longer the same question, so the grouping was computed
  once per layer where upstream computes it once. Four specifications in the wild corpus draw an
  error bar inside a grid; each needs further fixes to agree, so the count is unchanged.

- **A caption the channel nulls is as much the axis's `null` as one the axis block nulls.**
  `mergeTitleComponent` answers `null` for either side of the merge being it, and a layer that says
  its position needs no caption has said so for the axis the layers share. This compiler read the
  `null` only off the `axis` block, so a layer writing `"title": null` on its channel lost to
  whatever an earlier layer had named, and an axis the specification asked to leave unlabelled came
  out labelled. The `axis` block is still asked first, so a caption written there outranks a channel
  that nulls it. Two specifications in the wild corpus draw an error bar over a bar and null the
  error bar's caption so the two do not both name the axis; each needs further fixes to agree, so
  the count is unchanged.

- **A scale stands at the level that owns it, and a level stands before its children.**
  `assembleScales` walks the model tree and writes each model's own components before it recurses,
  so the order of a chart's scales is the order of its levels. A nested concatenation is a level of
  its own and may own a scale — one its plots share while the chart's other children do not — and
  ordering by the *plots* alone put such a scale among the scales of the first plot under it, which
  is after the level that owns it rather than before. Which level owns a scale is read off its name,
  a scale a level owns being called after it; one named for something the composition cannot see — a
  layer inside a plot — keeps its place after the levels. One specification in the wild corpus is a
  column whose second entry is a row of plots sharing a colour scale, and agreement with upstream
  goes from 1947 to 1948 of 1981.

- **Independence is asked of every level, and a level below may still share what the chart split.**
  `parseScaleCore` runs per model down the tree, so a concatenation of concatenations is two
  questions. Colour defaults to shared everywhere: a chart that states
  `"resolve": {"scale": {"color": "independent"}}` over a column whose second entry is a *row* of
  plots gives that row one colour scale, named for the row, where positions default to independent
  at every level and so do go all the way down. Named from the innermost plot regardless, such a
  chart came out with a colour scale for every plot in the row where the specification asked for one
  for the row — a legend each instead of one, and each drawn from a fraction of the rows. One
  specification in the wild corpus resolves its colours that way; its key is still drawn on the
  row's first plot rather than on the row, so the count is unchanged.

- **A grid's own bucketing of an instant stands above its cells' transforms.**
  `parseData` runs per model, top-down: a facet model writes its own steps and then its child writes
  its, so the column a grid is cut by is computed before any step the cell asked for. A chart written
  with the `column` shorthand has no cell of its own to ask, and its transforms are the grid's,
  standing above the bucketing instead. This compiler wrote the two models' bucketings together at
  the foot of the chain, so a trellis of years listed its `timeunit` after a `calculate` the cell
  asked for. One specification in the wild corpus is such a trellis, its cells ordering a stack by a
  stated colour domain, and agreement with upstream goes from 1946 to 1947 of 1981.

- **A time unit written as an object is named in the order its parameters were written.**
  `timeUnitToString` walks `keys` of the normalized object, whose own order `normalizeTimeUnit`
  preserves — its one rewrite is `{...timeUnit, ...{unit}}`, and putting an existing key back leaves
  it where it was. So `{"step": 5, "unit": "minutes"}` is called `_step_5minutes` and
  `{"unit": "minutes", "step": 5}` is called `minutes_step_5`: the same bucketing, two names. The
  name is what every column and every expression downstream is spelled with, so a specification that
  wrote its step first named a column upstream never writes — the transform wrote one column, the
  mark read another, and every row came out empty. `utc` is not a parameter but a prefix, being
  destructured out before the walk, and this compiler merely skipped it: a UTC bucketing asked for
  as an object was named as a local one. One specification in the wild corpus writes its step first,
  and agreement with upstream goes from 1945 to 1946 of 1981.

- **A channel the mark does not grow along reads its column as it stands, stack or no stack.**
  `positionAndSize` hands `midPoint` the stack, but only so that an imputed bin can be read by its
  middle: nowhere in that function does a stack put an `_end` on the column. The two ends of a stack
  are written by `rangePosition`, which is where a channel a mark grows along is settled. Suffixed
  in both places, a bar turned by a bucketed position — one that spans its two ends along the other
  axis, and so is only a five-unit marker along this one — was placed at the top of a total it is no
  part of; on a single row that is the same place, on several it is not. One specification in the
  wild corpus draws its buckets that way, and agreement with upstream goes from 1944 to 1945 of
  1981.

- **A ranged position's two ends are unioned above the per-channel domain, not instead of it.**
  `parseDomainForChannel` merges whatever the channel's own domain came out as with whatever its
  second channel's did. This compiler read the union as one of the per-channel shapes, so it stood
  behind the earlier ones: a bucketed position with a second column of its own contributed the bin's
  extent alone and the scale stopped at the last bucket's start, and a position given as a `datum`
  with a column beyond it contributed the constant alone. And once the union is read where upstream
  reads it, the band it unions with has to be the one upstream computes — `getBandPosition` answers
  nothing for a position given a second one of its own, there being no bucket to reach the end of
  when the mark spans what the two of them name, while a `bandPosition` the specification states is
  still a band. One specification in the wild corpus draws bars between a bucket's edges and a
  column of its own; it needs one further fix to agree, so the count is unchanged.

- **A bar is turned by a column that arrived bucketed, not by one it is about to bucket.**
  `orient` asks `isBinned(x.bin)` — `"binned"` or `{binned: true}`, a pair of edges the data came
  with, which the bar spans and which settles the orientation on its own. A bin the chart is
  *computing* settles nothing yet, and the question falls through to the rules below; a plain
  histogram gets the same answer from them anyway, its binned `x` being no measure and its `y` one.
  This compiler read it as any bin at all, so a bar whose bucketed `x` was given a second position
  of its own never reached the ranged rule: it was called vertical, and everything downstream
  followed — `y` became the band the bar grows along, so the stack was drawn there, the `y` scale
  took a `zero` it should not have had and lost its padding, and a marker five units tall came out a
  full column. One specification in the wild corpus draws its buckets that way; it needs two further
  fixes to agree, so the count is unchanged.

- **A step is that dimension's own, and a theme may state one dimension and not the other.**
  `getViewConfigDiscreteStep` reads `view.discreteWidth` for `x` and `view.discreteHeight` for `y`;
  `view.step` is the answer only where neither is set, being what `getViewConfigDiscreteSize` falls
  back to. This compiler read `view.step` and nothing else, so a document that spaces its bars
  thirty units apart drew them twenty — and every reader of a step reads it: the position scale's
  own, the arithmetic a grouped bar's band is widened by, the offset scale's range, the largest a
  sized point may be, and the width a rect takes where nothing else settles one. Where the themed
  size is a plain number the step is `DEFAULT_STEP` and not `view.step`, `isStep` being false once
  the fallback has been passed; that is upstream's own reading, and it shows in the one reader that
  asks for a step whether or not either dimension is sized by one. No specification in the wild
  corpus themes a step: this was found by reading `getViewConfigDiscreteStep`'s callers beside this
  compiler's.

- **A discrete position is sized by a step only where the theme leaves it to one.**
  `defaultUnitSize` takes the themed discrete size for a discrete domain and calls it a step only
  where that size is itself a step; `getViewConfigDiscreteSize` reads `view.height` before
  `view.discreteHeight` and answers a `{step: …}` only where the answer is one. So a theme that
  states a plain depth settles every strip in the document at that depth, however many categories it
  holds. This compiler wrote the depth out but went on calling it a step behind the theme's back,
  and it is a concatenation that asks: `parseNonUnitLayoutSizeForChannel` abandons the merge where a
  child's size is a step, so a column of themed strips came out with a size signal each instead of
  the one they share, and every name derived from it moved with them — the group's own height, the
  range of its scale, and every clamp an interval brush is bounded by. One specification in the wild
  corpus is a themed column of strips a brush is dragged across, and agreement with upstream goes
  from 1943 to 1944 of 1981.

- **A selection declared above a concatenation belongs to every plot in it.**
  `assembleUnitSelectionSignals` runs per unit model, and a parameter written on the chart is
  inherited by each of them rather than being the chart's alone. Three things follow, and this
  compiler had all three the other way. The machinery is written in each plot's own group, where the
  marks it watches are — kept at the top instead, one set of signals watched the marks of two plots
  at once and the pointer over either of them wrote the same tuple. The unit each tuple records is
  that plot's name — recorded empty, every plot's tuples claimed to come from the same unit and a
  selection resolved per plot could not tell them apart. And each view needs the identifier after
  its aggregate, `requiresSelectionId(model)` asking the unit model: the rows an aggregate makes are
  not the rows that went in, and a selection that remembers by identity has nothing to remember them
  by. One specification in the wild corpus picks rows that way from a row of plots, and agreement
  with upstream goes from 1942 to 1943 of 1981.

- **`unit` is unshifted after one view's selections, so a later view's controls go in front of it.**
  `assembleTopLevelSignals` runs once per view on one accumulating array: a view's controls are
  unshifted onto the front as its selections are walked, and `unit` is unshifted after that loop —
  but only where it is not there already. So `unit` lands in front of the first selection-bearing
  view's controls and behind every later view's, which go on being unshifted past it. This compiler
  wrote `unit` first always, so a concatenation whose *second* plot binds a legend listed the two
  the other way about. One specification in the wild corpus binds a legend that way, and agreement
  with upstream goes from 1941 to 1942 of 1981.

- **Which dimension a `"container"` size measures is asked of the signal's name.**
  `const isWidth = name.endsWith('width')` — and the name a **cell** carries is `childWidth`, whose
  capital W the test does not match, so a cell told to fill its container measures the container's
  *height* for its width and takes the themed height where there is nothing to measure. It is
  upstream's own slip, and it is what upstream emits: a chart drawn against a different answer would
  lay out differently from the one the specification's author is looking at. This compiler asked the
  channel instead, so a responsive concatenation measured the wrong way about. One specification in
  the wild corpus is a row of container-sized plots.

- **The pre-aggregation table exists where a domain reads it, not merely where a sort could.**
  Upstream builds a raw output node for every unit and its optimizer removes the ones nothing asked
  for, so the count is of *requests*. A scale whose domain the specification **states** never reads
  any table at all, whatever its sort says, and neither does one taken from a `datum`, a stack or a
  bin's own extent. This compiler asked the sort alone, so such a chart kept a raw table nothing
  read: it costs nothing to compute, the node having no transforms, but a named point in the flow
  spends a dataset name — every table the chart derived afterwards came out one number high, and
  every mark and domain that named one named the wrong table. A **bin** on a discrete scale is
  ordered by its own start, and that order is written on the domain entry rather than answered by
  `domainSort`: which table to read is that function's question, and a bin ordered by its own start
  still reads the table being drawn. One specification in the wild corpus is fixed, and agreement
  with upstream goes from 1940 to 1941 of 1981.

- **A line given a second position is a `rule`.**
  A line is drawn through its points and has one position per row; a second position asks for a
  segment, and a segment is what a rule is. `RuleForRangedLineNormalizer` rewrites the mark and says
  so. Left a line, such a view kept the mark and lost the second position with it: the far end of
  every segment was dropped, and a map of great circles came out as a line from each origin to
  nowhere. A column that arrived already binned is a span in itself, and its `x2` is the far edge of
  that span rather than the far end of a segment — so such a line stays a line. One specification in
  the wild corpus draws its routes that way, and agreement with upstream goes from 1939 to 1940 of
  1981.

- **A grid inside a concatenation reads its own plot's `resolve`, not the chart's.**
  A concatenation's plot that grids its cell is a facet model, and everything a facet model decides
  about its cells is decided from the `resolve` written on it. Two of those decisions were read off
  the chart instead, where a concatenation's own `resolve` speaks about its plots and says nothing
  about anybody's cells: the **count** a cell sizes itself by — a cell whose discrete position is
  its own has no width for the grid to share, so it counts its own categories — and whether the
  cells can be **aligned**, which cells of different sizes cannot be. Such a grid sized every cell
  from a width that does not exist and lined them up against it. No wild corpus specification is
  fixed outright by this — the three that write such a plot differ in other ways too — but each of
  them loses two of its differences.

- **A mark given a size of its own is placed by the edge its alignment names.**
  `vgAlignedPositionChannel` reads the mark's `align` and `baseline` and answers with the Vega
  channel that edge is: `x`, `xc` or `x2`, and `y`, `yc` or `y2`. This compiler asked only whether
  the mark was centred in its band, so every such mark was written with an `xc` — a picture aligned
  to the right and tucked into the corner of a plot was drawn half outside it, and one aligned to
  the left half a width too far along. A word the map has no key for is answered by the bare
  channel, which is what `BASELINED_Y_CHANNEL[…] ?? channel` comes to: a `"line-top"` baseline is a
  top for this even though the map does not list it. One specification in the wild corpus puts a
  picture in a corner that way, and agreement with upstream goes from 1938 to 1939 of 1981.

- **A compound time unit is taken apart by filtering the parts, not by reading the name.**
  Three names live inside another name: `milliseconds` holds `seconds`, and `dayofyear` holds both
  `day` and `year`. `containsTimeUnit` writes those three out by hand, and `getTimeUnitParts`
  filters the index rather than scanning, so the parts come back in the order the index lists them
  however the unit was spelled. This compiler read the name left to right and took the first unit
  that fitted, so `yeardayofyear` came out as a year and a **day**: the transform bucketed the day
  of the week rather than the day of the year, and the caption said so. One specification in the
  wild corpus buckets that way, and agreement with upstream goes from 1937 to 1938 of 1981.

- **Axes come out gridlines first and horizontals before verticals, in both passes.**
  `assembleAxes` reads a map keyed by channel and takes the two keys in turn, so the order an axis
  was *discovered* in never reaches the output. This compiler wrote them in that discovery order,
  so a chart whose first layer draws only a baseline listed that layer's `y` before the `x` the
  layer above it brought, and the two came out the other way round. The order is what Vega paints
  in: the gridlines of both channels stand behind every axis, and an axis behind the one after it.
  Four specifications in the wild corpus are layered that way, and agreement with upstream goes
  from 1933 to 1937 of 1981.

- **A band's range is measured against the size the level settled on, not the view's own.**
  `model.size` is the size a model was **given**, and a layer hands its members its own — which is
  its first member's, by the rule that settles a layer's size. Read as this view's own instead, a
  member that states nothing fell through to the theme where its sibling had already said the level
  is one step per category: a band chart whose second layer asks for a step of thirteen came out
  stretched across a themed width, with its bands as wide as the plot divided by their number. The
  theme still answers where nothing states a size, which is what makes a document that sizes every
  plot with `config.view.discreteWidth` size them. One specification in the wild corpus writes such
  a layer, and agreement with upstream goes from 1932 to 1933 of 1981.

- **A `resolve` written on a plot of a concatenation speaks about the layers inside that plot.**
  Every model in upstream's hierarchy carries a `resolve` of its own and each speaks about its own
  children: the chart's is about the concatenation's plots, and a plot's is about the layers within
  it. The innermost level to ask for independence settles the name, because it divides what the
  level above had already divided — `concat_0_layer_0_y` beside `concat_0_layer_1_y` rather than one
  `concat_0_y`. This compiler read the chart's `resolve` alone, so a plot that measures its two
  lines apart shared one scale between them: one axis where the specification had asked for two,
  and both series drawn against an extent that is neither's. Two levels bound the rule — a plot that
  **grids** its cell has the cell between it and its layers, and a `resolve` there speaks about the
  cells; a plot that is a single view has no children to divide at all. One specification in the
  wild corpus writes such a plot and another is brought most of the way, and agreement with upstream
  goes from 1931 to 1932 of 1981.

- **What a selection opens with is a row already in its store, written the way that store is.**
  Two arms of `assembleInit` were missing here. A selection that remembers rows **by identity** and
  was told which rows to start with says so the same way its store will — one row per identity,
  with no projection to name — and left out, such a chart opened with nothing picked however the
  specification had started it. And `assembleInit` maps a list element by element and hands
  anything else back as it stands, so a channel a brush's extent says nothing about is `null`
  rather than an empty extent: an empty one is a brush of no width, which filters every row out,
  where a null is the absence Vega reads as "not brushed along this channel". No wild corpus
  specification writes either, so the count stays at 1931 of 1981; both were found while reading
  `assembleUnitSelectionData` beside this compiler's own store.

- **A selection told what it starts with and nothing else is projected onto whatever that names.**
  "If no explicit projection (either fields or encodings) is specified, set some defaults. If an
  initial value is set, try to infer projections." A slider bound to `maxReported` remembers a
  `maxReported`, and a click started at `{"x": 5}` remembers the column `x` is drawn from. With
  neither read, such a selection fell back to remembering rows by identity: it had no field signal
  for the control to write into, no `tuple_fields` to say what it stored, and a store that began
  empty however the specification had started it — so a chart whose sliders were meant to filter it
  from the first frame filtered nothing until the reader moved one. An interval is the same rule
  seen from the other side: a brush started over a range of `y` is dragged along `y` alone, where
  before it was projected onto both positions and opened as a rectangle. A scalar starting value is
  not a projection, being the identity of a row. Three specifications in the wild corpus are
  written that way, and agreement with upstream goes from 1928 to 1931 of 1981.

- **The ticks a guide was told to draw are made into something Vega can read.**
  An instant is not a value Vega can be handed: `{"year": 2019, "month": "Jan"}` is a way of writing
  a date down and not a number, and a date written as text is text until something builds it.
  `valueArray` turns every one of them into the signal that does — the same `datetime()` a domain
  over instants is built from. This compiler copied a stated `values` list through as it stood, so
  Vega was handed an object where it wanted a number and drew no ticks at all where the
  specification had listed them. A tick on a guide over a **single** unit is a reading of that unit
  rather than a date — `4` on an axis of hours is four o'clock, `"Jan"` on an axis of months is
  January — and `utcmonth` is a month for this, the zone being the scale's business and not the
  tick's. Axes and legends alike. Three specifications in the wild corpus list their ticks that way,
  and agreement with upstream goes from 1925 to 1928 of 1981.

- **A step the partition is walked past is grouped by the grid's own columns as well as its own.**
  `moveFacetDown` walks the partition down past the cell's chain one node at a time, and each of the
  four nodes that group — an aggregate, a stack, a window, a join-aggregate — picks up the facet's
  fields on the way. A count a cell states is a count within that cell; hoisted above the grid
  without the grid's own columns it counts the whole table instead, and every cell of the trellis
  then draws the same number. This compiler did that for the aggregate an *encoding* asks for and
  not for one a `transform` states, so a confusion matrix computed per revision came out computed
  once over every revision at once. A grid's own transforms keep the grouping they were written
  with, the partition being appended after them and never moving past them — and a facet written in
  the *encoding* keeps them all, `mapFacetedUnit` moving the mark and the encoding down and leaving
  everything else where it was. One specification in the wild corpus states such a transform, and
  agreement with upstream goes from 1924 to 1925 of 1981.

- **A grid's own transforms run as well as its cell's, and above them.**
  `parseData` runs once per model, and a faceted chart has one model per level plus the cell's: the
  grid's pass writes its transforms and then the partition, and the cell's writes its own below. A
  chart that computes a column and grids a view that filters on it is two passes, not a choice
  between them. This compiler folded a grid's properties into its cell and let the cell's own win
  — right for a `data` or a `width`, wrong for a `transform` — so the grid's were dropped outright
  wherever the cell wrote any of its own, and such a chart filtered on a column nothing had written
  and came out empty. A grid whose cells are grids is the same rule at every level, outermost
  first. No wild corpus specification writes both, so the count stays at 1924 of 1981.

- **A layer is as wide as its first member, and as wide as itself where no member says.**
  A member's own size overrides the one the level above handed it — `{...parentGivenSize,
  ...(spec.width !== undefined ? {width: spec.width} : {})}` is the whole of that rule — and
  `parseNonUnitLayoutSizeForChannel` then merges the members', the first of them winning a
  disagreement. So a chart written `"width": "container"` whose layers are each 600 wide is 600
  wide: the members were handed the container and then said otherwise, and there is nothing left
  for the page to settle. This compiler read the chart's own size first, so the layers' width was
  never consulted and such a chart measured the element it was drawn in instead — a responsive
  width where the specification had asked for a fixed one. One specification in the wild corpus is
  written that way, and agreement with upstream goes from 1923 to 1924 of 1981.

- **A datum is placed the way a column is, half-band and all.**
  `valueRefForFieldOrDatumDef` writes a `value` where the definition is a literal and a `field`
  where it names a column, and everything after that is written the same way for both — including
  the half-band that puts a mark in the middle of its band rather than on its edge. This compiler
  answered a datum from a branch of its own and stopped there, so a rule drawn at a named category
  stood on the boundary between two bands instead of through the middle of one. The bucketing
  branches stay a column's: `isTypedFieldDef` gates them on the definition naming one, so a literal
  written with a `timeUnit` or a `bin` is placed at the literal, which is what it says. No wild
  corpus specification places a datum that way; the divergence was found while reading the two
  branches side by side.

- **A layer member's channel replaces the chart's unless it names something to measure.**
  `mergeEncoding` spreads the chart's definition under the member's only where the member's is a
  field or datum def — that is what lets a shared `x` state the type and a member's `x` name only
  the column — and everything else takes the channel over outright. This compiler spread any two
  objects together, so a member drawing its label at the corner of the plot, `{"value": "width"}`
  for its `x`, came out still measuring a column: placed against a scale it had said it did not
  want, filtered for the rows that column had no value in, described by a field it does not show,
  and contributing to a colour domain it takes no part in. A `condition` that names a column
  inherits into the condition rather than into the channel, and an empty `{}` is how a member says
  it has no such channel at all. Four specifications in the wild corpus write a layer that way, and
  agreement with upstream goes from 1919 to 1923 of 1981.

- **The column a grid is split by is read before it is cut.**
  `getImplicitFromEncoding` is asked of a facet model as much as of a unit, and its answer goes in
  between that model's transforms and its bucketing — `parseData` runs the same sequence for every
  model there is. A cell's encoding no longer mentions the column a grid is split by, a facet
  saying nothing about what a cell looks like, so this compiler built the parse from the cell's
  encoding alone and never asked for it. The column stayed as it arrived, and a `timeunit`
  bucketing text found nothing to bucket: every cell of such a grid was cut from a date that was
  never a date. The grid's own columns are read first, its model's pass running before its child's,
  and where the flow forks below the partition the parse stands above it with the rest of that
  pass. Two specifications in the wild corpus split a grid by a column stated as an instant, and
  agreement with upstream goes from 1917 to 1919 of 1981.

- **A trellis caption is written the way the header says to write it.**
  `assembleHeaderTitle` reads `format` and `formatType` off the header and hands them to the same
  `formatSignalRef` a mark's text goes through. This compiler read them too, but only after it had
  already answered: a date was captioned by the clock and a bucket by its two edges before the
  question was asked. A trellis of months written `{"format": "%b %y", "formatType": "time"}` was
  therefore captioned `%b %d, %Y`, and one of buckets written `{"format": ".2f"}` with no specifier
  at all. The order is now upstream's — a custom format type first, being the name of a function
  the embedding page registered; then the theme's own writer, and only where the header asked for
  neither of its own; then the clock, where a stated specifier beats the bucketing; then the
  number, where the theme's format applies to a measured column alone. A bucket asks for the
  theme's writer itself, since a grid wrapped on one is a `facet` channel and its default type is
  `nominal` however the field is measured. One specification in the wild corpus captions a trellis
  of months that way.

- **A stated scale type is checked against its channel and its field before it is used.**
  `scaleType` asks two questions of a `scale: {"type": …}` and drops it for the default on either
  refusal: whether the **channel** can carry such a scale — there is no band of colour, and a shape
  chooses between symbols so only a scale whose range is a list can drive one — and whether the
  **field** can sit on it, a `threshold` over a list of country names having no extent to cut into
  pieces. This compiler took whatever was written, so a chart asking for a threshold scale over its
  nominal `shape` handed Vega a scale it could make nothing of, and drew a second legend besides. A
  `datum` skips the second question, a literal carrying no measurement to disagree with. The
  refusal is reported rather than silent. One specification in the wild corpus states such a scale,
  and agreement with upstream goes from 1916 to 1917 of 1981.

- **A position stated on the mark is a value ref like any other, expression and all.**
  `{"mark": {"type": "bar", "x": {"expr": "childWidth + 5"}}}` places a bar relative to a size the
  chart computes — five units past the plot it stands beside — and `signalOrValueRef` turns that
  expression into a signal. Every other mark property already went through this compiler's own
  `literalRef`; the two positions did not, so such a mark was handed an object where Vega wants a
  number and drawn at nothing at all. A number is still a value and the words `width` and `height`
  are still a reference to the enclosing group's own size. One specification in the wild corpus
  places a bar that way, and agreement with upstream goes from 1915 to 1916 of 1981.

- **A number format is taken only where it is a string; a time format on its truthiness.**
  `numberFormat` asks `isString` of the stated format and falls through to the configured one
  otherwise, so an axis written `{"format": {"condition": …}}` over a measure has no format at all —
  Vega has no conditional format, and there is nothing else for such an object to mean. `timeFormat`
  asks only `if (specifiedFormat)`, so the same object written over an instant is passed through as
  it stands. This engine copied whatever was stated onto the axis, so the object reached Vega and
  the theme's own number format never got its turn. One specification in the wild corpus writes one
  over a measure, and agreement with upstream goes from 1914 to 1915 of 1981.

- **A column whose name holds a dot is written with that dot escaped.** `replacePathInField` splits
  the access path, escapes what is inside each step and joins them with an escaped dot, because
  Vega reads an unescaped one as a step into a nested object. A column called `properties.NAME` is
  a name with a dot in it — a GeoJSON feature's flattened property is the usual way to get one —
  and written bare it tells Vega to look a level in and find nothing. Two places wrote it bare: the
  field a **selection** remembers a value by, where the store then compares against a value no row
  has and nothing ever matches; and the field a **`timeunit`** transform buckets, where the bucket
  is cut from undefined on every row. `vgField` already escaped it everywhere else, which is why
  the encoding read the column correctly in the same chart. One specification in the wild corpus
  picks countries out of a map that way, and agreement with upstream goes from 1913 to 1914 of 1981.

- **A themed value of one of the nine is written onto the axis whatever block it came from.**
  `(propsToAlwaysIncludeConfig.has(property) && hasConfigValue)` stands beside the block's own
  source in upstream's condition: `grid`, `translate`, `format`, `formatType`, `orient`,
  `labelExpr`, `tickCount`, `position` and `tickMinStep` are written out even from a block Vega
  knows, because Vega either has no such property or means something else by it. This engine
  applied that rule only where the property also had a rule with something to say, so a theme
  asking every date axis for five ticks was read and dropped — `tickCount` has no rule on a band
  scale, there being no continuum to count along, and `config.axisX` is a block Vega knows. A
  property that is not one of the nine is still left to Vega. One specification in the wild corpus
  themes its tick count that way, and agreement with upstream goes from 1912 to 1913 of 1981.

- **A mark that switches its tooltip off says so, and stops being reachable.** `tooltip` is one of
  Vega's own mark properties, so `markDefProperties` writes whatever the mark definition states as
  a value — `null` and `false` included — and the tooltip encoder that runs afterwards overwrites
  it wherever it has something to say. This engine took the property off that pass entirely and let
  the encoder answer alone, so a mark written `{"tooltip": null}` came out with no tooltip entry at
  all. And `interactive` reads the **truthiness** of it: asking whether the property was stated
  made such a mark the one in a layer that swallowed the click, where upstream leaves it
  `interactive: false` so the click falls through to the layer whose selection it belongs to. One
  specification in the wild corpus switches a tooltip off that way, and agreement with upstream goes
  from 1911 to 1912 of 1981.

- **A theme's background is taken only where it is truthy, as its padding is.** `initConfig` takes
  `background`, `lineBreak` and `padding` off the configuration and puts back only the ones that
  are truthy, so a theme saying `{"background": null}` — a document whose charts are drawn on
  whatever is behind them — is a theme with no background at all. This engine wrote the null out as
  the chart's own background, and an empty string likewise. A background the **chart** states is
  still written as it stands, null included: that one is not the theme's to drop. One specification
  in the wild corpus themes it away, and agreement with upstream goes from 1910 to 1911 of 1981.

- **Whatever a specification states as a size is the size, a step object aside.**
  `parseUnitLayoutSize` puts the specified size into the layout component without asking what kind
  of value it is — `isStep(specifiedSize) ? 'step' : specifiedSize` — so a chart written
  `{"width": "1024"}` is 1024 wide. This engine read a number and nothing else, so such a chart came
  out at the view's own default of three hundred, and on a discrete scale the step arithmetic ran
  where a stated size should have stopped it. The string stops being one at the **hoist**:
  `topLevelProperties[signal.name] = +signal.value` coerces what moves to the top of the chart, so
  the chart's own width is a number while the signal a plot of a concatenation keeps carries the
  string as written. Two specifications in the wild corpus state a size as a string, one of each
  kind, and agreement with upstream goes from 1908 to 1910 of 1981.

- **A parameter belongs to the mark that was written, not to what it expands into.** A line that
  draws its own points is two marks, and the parameters go on the **first** of them alone: they
  were declared on the mark the specification wrote, and the overlay is something the normalizer
  added. This engine handed them to every member, so one declaration was claimed twice — invisible
  until a second plot declares the same name, because that plot then found its own declaration
  already taken and reacted to nothing at all. A **composite** mark takes none at all: its
  normalizer lifts the parameters off the specification and does nothing with them, so the summary
  is drawn and nothing reacts. Upstream says so in a warning and has an issue open about it — what a
  click on one of the five marks a box plot draws would pick is the question it has not answered —
  and this engine built the whole selection, drawing a chart that reacts where upstream's does not.
  It is reported rather than dropped in silence. Two specifications in the wild corpus are a
  concatenation whose plots both declare one name, and agreement with upstream goes from 1906 to
  1908 of 1981.

- **A view that writes both spellings keeps only what its `selection` block converts to.** The
  compatibility normalizer spreads the rest of the unit and then writes `params:` after it, so what
  the unit already had is **overwritten** rather than added to: a chart that mixes a version 4
  `selection` with a version 5 parameter is drawn with the converted selections and nothing else.
  This engine appended, so such a chart came out with machinery upstream never builds — a store,
  the tuple and modify signals that follow it, and the cell signals beside them. The chart's **own**
  parameters are the exception, and only those that select nothing: `extractTopLevelProperties`
  reads them off the specification as written, before any normalizer runs, so a slider declared
  beside a `selection` at the top of a chart is still a slider and one that selects is not. Three
  specifications in the wild corpus mix the two spellings on one view, and agreement with upstream
  goes from 1903 to 1906 of 1981.

- **A wrapped grid whose values are listed is ordered by the place each cell holds in that list.**
  The list is a stated sequence and a cell's place in it cannot be read off the column being
  faceted on, so the place is computed onto every row and the grid takes the greatest of each
  cell's — every row of a cell carrying the same number. Both the grid's own value list and the
  partition it cuts have to carry it up. This compiler wrote the column and then ordered the grid
  by the faceted column anyway: the two places that carry it were written for an aggregate `sort`
  and answered nothing for a list, so a wrapped trellis with a stated order came out with its cells
  in whatever order their column happened to come in. The index is carried under the name it
  already has, where an aggregate's is suffixed with the faceted column — it is computed once above
  the grid rather than a second time per cell, so there is no second column for it to collide with.
  Four specifications in the wild corpus are that trellis, and agreement with upstream goes from
  1899 to 1903 of 1981.

- **A caption turned to a stated angle is anchored through its band's own axis.**
  `defaultHeaderGuideAlign` and `defaultHeaderGuideBaseline` both open with "if the angle is
  stated" — a caption left at whatever angle the renderer chooses is left at whatever anchor it
  chooses too — and which way a stated one turns is the **band's** question. A row's captions run
  down the side of the grid and are anchored as a `y` axis's labels are; a column's run along the
  top and are anchored as an `x` axis's. This compiler asked it of rows alone and answered the
  baseline with a flat `middle`, so a column's caption never had a baseline at all — one at no angle
  sits on `bottom` — and a row's turned a quarter of a turn was centred where upstream puts it on
  `top`. A caption anchored to one end of its band is pushed to that end whatever angle it is at,
  and the angle is read through the theme as every other header property is. The angle is read as
  **written**, negatives and all: neither rule normalises a number — only the expression form of
  one — so a caption turned to `-90` is anchored by the arm of the rule that reads `angle <= 45`,
  and turning it into `270` first sends it down another. Four specifications in the wild corpus
  state a column caption's angle, and agreement with upstream goes from 1895 to 1899 of 1981.

- **The column a stated order writes is a node of its own, one per channel.** Each is its own
  `CalculateNode` upstream, and a node is what the fold works on: two members of a cell that order
  their marks by the same list write the same calculate, so those two fold into one and whatever
  else either of them writes stays below the fold. This engine wrote a view's columns as a single
  node carrying them all, which is equal to neither of the others — so nothing folded, and the
  member that ordered only its bars was handed the column that ordered the other's colours as well.
  Four specifications in the wild corpus are that trellis. They are one difference from agreement
  after this, not none, so the corpus count is unchanged at 1895 of 1981. Nothing changes for a
  chart whose columns have nothing between them: those are still written in one table, the split
  being in the flow rather than in the writing.

- **What a member of a trellis's cell writes for itself is written below the partition.**
  `moveFacetDown` hoists a cell's chain above the partition one node at a time, and the walk runs
  while the partition has a **single** child: a cell of one view is that, and its own steps climb
  until they meet the named point the scales read; a cell of several is not, so the walk stops at
  the fork and every member's own steps stay below, computed over the rows that cell was handed.
  The fold that makes two members' identical steps one node runs after the walk — it is in the
  second pass, with the facet moved between the two — so a step both members write is folded below
  the partition rather than hoisted above it. This engine built the whole of the **first** member's
  chain above the partition and every later member's below it, so one member's sort index, buckets
  or instants stood above a cut the others' stayed below. The facet model's own pass is the only
  one that ends above it, and its transforms, its buckets and the columns its cells are ordered by
  still stand there. Agreement with upstream goes from 1894 to 1895 of 1981.

- **A key a trellis resolves per cell stands in the cell, not beside the grid.** `parseNonUnitLegend`
  merges a child's key up into the composition only where the resolve says shared, and
  `parseGuideResolve` answers `independent` for any channel whose scale is independent. A key is a
  reading of one scale — its swatches are that scale's colours — so a trellis whose cells colour
  themselves has a key per cell, written in the cell group beside the scale it reads. It is the
  **channel** that is asked and not the scale: `{"legend": {"color": "independent"}}` is a key per
  cell for a scale every cell shares, which is a reader's answer to a grid too crowded to carry one
  key beside it. This engine placed a key by the composition alone — inside a plot of a
  concatenation, and otherwise beside the chart — so a trellis's own key was written beside the
  grid, drawn from a scale that does not exist at the level it was written on. Two specifications in
  the wild corpus are that chart, and agreement with upstream goes from 1892 to 1894 of 1981.

- **A channel that names a column only under a test is a dimension of the stack all the same.**
  `channelHasField` counts a conditional field def and `getFieldDef` then reaches into the condition
  for it, so a colour that is a measure where a row was picked and grey otherwise orders the stack
  exactly as an unconditional one would. This engine read the unconditional part alone, so such a
  chart came out stacked in no order at all — `sort: {"field": [], "order": []}` where upstream
  sorts by the column the condition names. Every entry of a channel written as a list now counts as
  well, not the first alone; the guard reads those entries differently from a lone definition, and
  faithfully so — `some(channelDef, fieldDef => !!fieldDef.field)` asks each entry for a field of
  its own, so a list of conditions names no column where a single condition does. Two
  specifications in the wild corpus stack by a condition, and agreement with upstream goes from
  1890 to 1892 of 1981.

- **A channel summarised by a word that is no operation is summarised by nothing.** `initFieldDef`
  reads `AGGREGATE_OP_INDEX` for the word as written and **deletes** what it does not find, so
  `"Mean"` is no more an operation than `"null"` is. The channel is then the plain column it names:
  the field keeps its own name, the axis its own title, and a bar whose measure is no longer
  summarised stacks — a stack being what an unsummarised measure over a category is. This engine
  passed the word through, so `{"aggregate": "null"}` reached Vega as an `aggregate` transform
  asking for an operation called `null`, and every column that summary would have produced was
  named after it: `null_Salary` beneath an axis reading `Null of Salary`. The word is dropped before
  the channel is asked whether it has anything left to draw and before its type is settled, both of
  which upstream decides underneath the deletion. Two specifications in the wild corpus write one,
  and agreement with upstream goes from 1888 to 1890 of 1981.

- **A layer that reads a table of its own is no child of the grid it is drawn in.** `parseRoot`
  hands a child the partition its parent cut only where the child states no `data`; one that states
  its own starts a root of its own, so its chain stands *beside* the grid rather than below it. Two
  things follow, and this engine had neither. Its marks read that chain — the same rows in every
  cell, which is what such a layer is written for — where they were being drawn from the rows the
  cell was handed. And `moveFacetDown` counts the partition's *children*, so a cell of three layers
  two of which read their own tables is **one** child: the cell's own chain hoists above the grid
  as a single mark's would, and the grid's own value lists stand where the walk reached it rather
  than at the end of the list. Eight specifications in the wild corpus are that shape — a trellis
  of maps, a choropleth in each cell and the same outlines over every one of them — and agreement
  with upstream goes from 1880 to 1888 of 1981. A facet whose **cell** states its own table is the
  one shape of this still outstanding: the grid then partitions a chain no view here stands for.

- **A theme may take the heading off every grid in a document.** A header's `title` is read through
  `getHeaderProperty` like every other header property — the header's own block, then the family for
  its channel, then `config.header` — so `{"config": {"header": {"title": null}}}` says once what a
  chart whose cells caption themselves would otherwise say on each of its grids. The heading goes,
  and so does the room the layout was keeping for it. This engine read the definition's own block
  alone, so such a chart came out with a heading over every grid and a `columnTitle` offset holding
  space for it; six specifications in the wild corpus theme it that way, and each of them differs
  from upstream in a second place this does not touch.

- **A size a row of plots merges on may be `"container"`, and then it is a signal.** The hoist
  upstream does at the end of assembly is for a signal *carrying a value*: a plain number named
  `width` is the chart's width and is written as one, while a `"container"` size has no number to
  hoist — the page has to be measured first — so it stays a signal, measured at first render and
  again on every resize. `parseUnitLayoutSize` keeps the string as the layout size, which is what a
  level above compares when it merges its children: two plots asking the page for their width agree,
  and what they agree on is to ask the page. This engine answered with the view's own default
  instead, merged them on that number and wrote it out as the chart's width — so such a chart had a
  width of its own and never measured the element it was drawn in. Four specifications in the wild
  corpus are a column of plots each asking the page for its width.

- **A legend that states the colour of its swatches takes the mark's paint off them.** A swatch
  cannot resolve a *scaled* paint — a size legend's swatches are all one colour, size being what
  they show — so it is drawn in a base colour at the mark's opacity. Unless the legend named a
  colour for them, and then `symbols` deletes the fill outright: the base colour this compiler wrote
  would be painted over by the legend's own and the opacity beside it applied twice. Three
  specifications in the wild corpus state one, each a size legend beside a colour legend. The same
  is true of the outline, where a stated `symbolStrokeColor` takes the mark's off — as a scaled
  outline does, the swatch having no way to resolve one.

- **A window over the whole partition, computing nothing a window alone can compute, is a
  join-aggregate.** Every row of the partition gets the same answer, and Vega has a transform that
  says exactly that — upstream switches to it "when the window does not rely on any particular
  window ops or frame". `[null, null]` is how a specification asks for the whole partition, the
  commonest window there is (*this row against the median of all of them*), and this compiler wrote
  a window transform instead: a `sort`, a `frame` and a list of nulls for parameters no operation
  there takes. Three specifications in the wild corpus ask for it. A stated `sort` changes nothing,
  there being nothing for an order to do over a whole partition; an operation only a window can
  compute, a one-sided frame, or no frame at all leaves it a window.

- **Two layers' projections merge when one of them said nothing.** `mergeIfNoConflict` treats a
  member that stated nothing as agreeing with one that did, and takes the one that spoke. This
  engine compared the two specifications for equality, so a map layered under another map where only
  the upper one names its kind came out with a projection each — and two projections fitted to two
  different sets of outlines draw the same country at two sizes. Six specifications in the wild
  corpus layer their maps that way. The *order* of what a merged projection is fitted to follows from
  how upstream builds it: the component starts as a copy of the fold's own data — whichever child the
  fold ended on — and every fitted child is appended after it, so the child that spoke is fitted
  first. Where the two disagree, or where one is placed by hand and the other fitted, each member
  keeps its own.

- **A themed axis property beats a derived one, and who applies it decides whether it is written
  out.** Three rules in one place, all of them `parseAxis`'s. A value this compiler derived is used
  only where the theme said nothing, so a themed `format` replaces the specifier a time unit would
  have produced and a themed `tickCount` replaces `ceil(width/40)` — this engine settled `format`,
  `formatType`, `tickCount` and `tickMinStep` without asking the theme at all. Where the theme did
  speak and Vega can apply it itself, the axis says nothing: a `config.axisX.title` reaches the chart
  through the Vega configuration written beside it, and writing it out named the axis twice. And a
  property on `propsToAlwaysIncludeConfig` — `grid`, `translate`, `format`, `formatType`, `orient`,
  `labelExpr`, `tickCount`, `position`, `tickMinStep` — or a themed value that is a **signal** or a
  conditional is written out even from a block Vega knows, Vega being unable to apply those from its
  own configuration. Four specifications in the wild corpus theme their axes that way. A caption the
  *channel* states is explicit, as `isExplicit` says in as many words, so it is taken before the
  theme is asked.

- **A selection's value may be a scalar, and then it settles every projection.** A tuple names the
  channel a projection is over or the column it reads; a scalar names neither — `{"value": "US"}`
  beside `"fields": ["cont"]` — and upstream calls it smoothing the gradient from a variable
  parameter to a point selection. This engine read every value as a tuple, so a scalar one found
  nothing in it: the chart opened with nothing picked and, where a control was bound to the
  selection, with the control empty. Five specifications in the wild corpus open that way, all of
  them a picker over one column.

- **A mark's fill and stroke are read under their own Vega names, not only under `color`.** `color`
  answers for the one the colour *is* — the fill of a filled mark, the stroke of a hollow one — and
  each of the two is looked up under its Vega name whatever the mark is filled with. So a theme that
  strokes every point black, `config.point.stroke`, strokes a **filled** point too, and a
  `config.mark.fill` fills a line that is not filled at all. This engine read `color` alone, so such
  a theme was read and dropped; five specifications in the wild corpus theme their marks that way.
  The style blocks are deliberately not in that chain: a style block is something *Vega* applies,
  the mark carrying its names in `style`, so only a `color` written in one — a name Vega has never
  heard of — is resolved here.

- **A themed axis property Vega cannot apply is written onto the axis, on the parts it belongs to.**
  A configuration family named after a *scale* — `config.axisQuantitative`, `config.axisTemporal` —
  is Vega-Lite's own, and Vega has never heard of it, so a property found there has to be resolved
  onto the axis or nothing acts on it: upstream writes out every property whose `configFrom` is not
  `vgAxisConfig`. This engine wrote out only the handful it had a rule for, so a theme colouring
  every measured axis or turning its labels to a stated font was read and dropped. Five
  specifications in the wild corpus theme their axes that way. Which *part* each property lands on
  is `AXIS_PROPERTY_TYPE`, and four of its `both` entries were being treated as the axis proper's
  alone — `tickOffset` among them, which upstream's comment says is "needed to be applied to grid
  axis too, so the grid will align with ticks".

- **A row a selection opens with says which cell of the grid it was picked in.** Inside a facet the
  `unit` a tuple records is not a name but the cell's name and the values that cell holds, since
  every cell is the same model drawn once per value — `unitName` spells the grid's channels into it.
  This engine wrote the declaring view's plain name into the store, so a trellis opening with one of
  its cells brushed had that row belong to no cell at all, and every test of the selection compared
  it against a unit that never matched. Four specifications in the wild corpus open that way. The
  store's copy is the one place the name is *not* quoted: a row already in the store is data, where
  every other use of the name is spelled into an expression a signal computes.

- **A grid's sort index is written above its cells'.** `model.parse()` walks the tree top-down, so a
  facet model parses its data before its child does and `parseAllForSortIndex` writes the grid's
  index above the cell's chain; below it, the cell's own channels are indexed in the order the
  encoding lists them. This engine lifted the facet channels out of the encoding and appended their
  indices, so the formulas came out the other way about — four specifications in the wild corpus are
  a trellis whose columns *and* whose marks are listed in stated orders, and every one of their
  formulas was in the wrong place.

- **The parse a specification stated is read before the one this compiler inferred.**
  `ParseNode.makeExplicit` runs before the transforms and the implicit parse from the encoding after
  them, so where the two meet the stated half is the one above — and the formulas a parse writes come
  out in its insertion order. This engine added the stated half last, so a table stating how to read
  one column and leaving another to be inferred read them in the opposite order to upstream. It shows
  on a table written *out* in the specification, where Vega has already ingested the rows and a parse
  is a formula rather than an instruction to the loader; one specification in the wild corpus carries
  such a table. The two halves settle the same column as `Split(explicit, implicit)` does: the stated
  one wins, and a stated `null` denies the inferred parse altogether.

- **A transform that was not told what to call its outputs still writes columns.** A parse cannot
  climb past a step that produces what it reads — and the intersection is taken over path
  *prefixes*, so a step producing `properties` blocks a parse of `properties.name`. This engine
  asked each step only for its `as`, so a `lookup` that brings the secondary table's columns in
  under their own names looked like a step that writes nothing: the flatten formula climbed above
  the lookup and read a column the source table has never had. **Seven** specifications in the wild
  corpus join a table that way and then name a path inside what it brought in — a world map looking
  up a country's shape and captioning it by `properties.name`. The names a transform gives itself
  are upstream's, one per node class: a lookup's are the secondary table's `values`, a fold's are
  `key` and `value`, a density's are `value` and `density`.

- **A selection bound to a control opens at the value it was given.** The value is a *list* of tuples
  — `array(selDef.value)` in `parseSelectionProject` — of which a bound control shows the first, and
  a lone tuple is a list of one. That is how a Vega-Lite 4 selection arrives: its `init` is a single
  object, and the compatibility pass hands it over as the parameter's `value` unchanged. This engine
  read only the list form, so such a control started at nothing — a chart that opens showing every
  row where the specification asked for one, which is a different chart before anybody touches it.
  **Six** specifications in the wild corpus open that way. The tuple is read by channel first and
  then by column, which is how a selection over a renamed or bucketed field says where it opens.

- **A channel whose legend is switched off still names its scale in the legend it merges into.** A
  `LegendComponent` is built with `getLegendDefWithScale(model, channel)` *before* the disable is
  read, and `assembleLegends` merges components by field whatever their disable says — so a chart
  telling its lines apart by colour **and** by dash pattern keeps one key, and that key shows both:
  the dashes' own `"legend": null` says only that there is no *second* key for them. This engine
  passed over a disabled channel entirely, so such a key came out showing colours alone and the
  dashed line in it was drawn solid. One specification in the wild corpus is that chart. Which
  legend survives is settled as every merged property is, so the same two channels with nothing
  stated on the colour still lose the key altogether.

- **The far end of a position takes the base channel's nudge, unless the far end was spoken of.** A
  mark nudged round the circle by a `thetaOffset` is nudged at *both* ends of its wedge, or the
  wedge is drawn a different size rather than in a different place. This engine asked each end for
  its own offset, so a donut rotated that way came out with its slices starting where they were
  asked to and ending where they were not; one specification in the wild corpus is that donut, and a
  stacked bar with an `xOffset` is the same shape in Cartesian coordinates. Upstream's test is for
  the **channel** and not for its offset — `channel in encoding || channel in markDef` — so a
  `theta2Offset` alone does not claim the far end.

- **A `text` channel may be written as a condition, and goes through `wrapCondition` like every
  other channel.** Its conditions are built by the same reference builder as its unconditional part
  and become a Vega production rule — an array whose entries are tried in order, the last of them
  untested. This engine read the unconditional part alone, so a label written *entirely* as a
  condition came out with no text at all, and a label whose condition a selection drives came out
  showing its fallback whatever was picked. Two specifications in the wild corpus label a chart that
  way. A lone entry carrying a test is written as a list even so, upstream's own comment saying why:
  "we must use array form valueRefs if test exists, otherwise Vega won't execute the test".

- **A lookup produces the columns it brings in, so nothing loads them.** `ancestorParse` records what
  each transform produces as it walks the list, and a produced column is dropped from the implicit
  parse below it: it is not in the table being loaded, so asking the loader to read it as a date
  names a column that source has never had. This engine looked for the brought-in columns under the
  transform's own `lookup` property — which is the column of *this* table the lookup matches on, and
  is a string — so it found none, and a date column arriving through a lookup had the loader asked to
  parse it in a table it is not in. One specification in the wild corpus joins a table that way. The
  names are the secondary table's `from.fields`, or the `as` that renames them, and it is one or the
  other: a column renamed on the way in leaves the name it had free.

- **A filter's comparison says nothing about its column when the comparison is falsy.**
  `getImplicitFromFilterTransform` gates the whole reading on `if (val)`, so `{"gt": 0}` — the
  commonest filter there is, *keep the rows that have a value* — leaves the column loaded as it was
  found, and so do a comparison against the empty string and one against `false`. This engine asked
  what kind the comparison was and got an answer for all three, so it asked the loader to parse a
  column upstream leaves alone. One specification in the wild corpus filters that way. The
  `timeUnit` is asked outside that gate and still settles the column whatever the comparison was.

- **A stated `"title": null` on any layer takes the caption off the whole axis.** Two layers over one
  axis each contribute a title and upstream joins them with a comma — a shared axis says what it is
  showing — but a **null** is not a contribution to join: it is the statement that this axis has no
  caption, and `mergeTitleComponent` answers `null` for either side being it, whatever the other
  says. That is how a layer added to a titled chart leaves the titling to the chart. This engine took
  the null as its own view's contribution and kept the sibling's, so such an axis came out captioned
  with the other layer's field. One specification in the wild corpus differs for that.

- **An axis reads the style blocks it names.** `getAxisConfig` asks `config.style` for the blocks the
  axis named *before* any configuration family, which is how a document keeps its axis styling in one
  place and points an axis at it by name — and the only way to reach a property no family can state,
  a `labelExpr` in a style block writing the labels of every axis that names it. This engine asked
  the families and not the styles, and **forwarded** the `style` property to Vega instead, which is
  not one of `AXIS_COMPONENT_PROPERTIES` and never reaches an axis upstream. The two are not the
  same chart: Vega applies a style block to the axis as a whole, where Vega-Lite resolves it first
  and lets the axis's own properties and its own rules outrank it. A `"grid": false` in a style
  block, for one, takes the gridlines off before there is an axis to put them on, so the whole grid
  axis is never written. Two specifications in the wild corpus differ for that. A configuration
  family may name style blocks too — `config.axisX.style` — and those are the *last* word rather
  than the first, behind everything the families themselves state.

- **A mark is clipped because the scale under it is driven by a selection, and only where one is.**
  `scaleClip` asks the position scales whether they carry a `selectionExtent`; this engine asked the
  *selection* whether it was bound to the scales. The two part company when the binding is
  **refused**: a categorical position has no halfway between two of its values, so
  `scaleBindings.parse` warns and passes over that channel, and a heatmap with a `"bind": "scales"`
  interval over it is clipped for a pan that cannot happen. One specification in the wild corpus is
  that chart. The question is now asked of the scale that was actually driven — a `domainRaw` is what
  a driven scale carries — and asked of the **plot's** position scales rather than the view's, since
  `getScaleComponent` walks up the model tree: a layer member that encodes no position of its own is
  measured by its layer's, and a text label beside a panned scatter is clipped along with it.

- **A `view` block names the style its plotting area is drawn with.** `assembleGroupStyle` asks the
  view for its `view.style` before deciding anything, `cell` being a default like any other: a chart
  writing `{"view": {"style": "myStyle"}}` is asking for its own style block instead, which is how a
  document paints the paper behind one chart of a row differently from its neighbours. This engine
  derived `cell` or `view` from the encoding and never asked, so such a chart was drawn with the
  default and its style block applied to nothing. One specification in the wild corpus is a row of
  three plots, the last of which names two styles of its own — and several is what a cell of a
  trellis may now be drawn with too, its style having been narrowed to a single name on the way in.

- **A mark may ask not to be sorted, and says so on the mark.** A path is drawn along its own
  dimension by default, or nothing would keep it from doubling back; a chart whose path is a
  *route* — a trail whose width tells a story about a journey — has to be drawn in the order its
  table holds, and `{"mark": {"type": "trail", "order": false}}` is how it asks. `getSort` reads
  that through `getMarkPropOrConfig`, so a style or the theme may ask for it too. This engine read
  only half of the other way to say it, a `null` written on the `order` **channel**, where upstream
  reads `isNullOrFalse` there and on the mark both — so such a chart was sorted left to right and
  its route came out re-drawn. One specification in the wild corpus is that chart.

- **A header may ask for its bands without their captions.** `"header": {"labels": false}` takes the
  captions off and keeps the heading over the grid, where `"header": null` — the only shape this
  engine read — takes both. The band itself stays either way: it is also where a shared axis is
  drawn, and `if (title || hasAxes)` is what decides whether there is a band at all. So a grid whose
  cells name themselves, a small-multiples chart whose colour legend already says which row is
  which, was captioned twice. Two specifications in the wild corpus ask for it. The flag is read
  from the header and from `config.header` and from nowhere else: it is the one header property that
  does not go through `getHeaderProperty`, so a theme naming one direction alone does not turn them
  off.

- **The side a header hangs off decides which band of the grid it is in.** `getHeaderChannel` asks
  the header's own orientation, not the channel it captions: a column facet whose header is moved to
  the right is a **row** header, running down the side of the grid, and its heading is roled, turned
  and anchored as a row's. This engine read the channel, so such a heading was laid out across a
  grid it runs down. Two consequences of the same reading were wrong with it. A caption whose side
  points *across* its own band is not drawn in that band — there is one caption per band and nowhere
  along a band running the other way to put it — and `assembleLabelTitle` moves it onto the **cell**
  instead; this engine drew it in the band and left the cells uncaptioned. And a heading moved to a
  trailing side is anchored at the end of the band it moved into, which is asked of the *heading's*
  own side rather than the captions': a header may move its captions and leave its heading where it
  was. Two specifications in the wild corpus differ for that. `header.orient` — the shortcut that
  sets both sides at once — is now expanded into `labelOrient` and `titleOrient` where
  `normalizeFieldDef` expands it, which is also what carries the side onto the caption.

- **How a chart is sized is settled twice, and the second pass knows what the first cannot.**
  `normalizeAutoSize` runs before anything is compiled and knows the *shape* of the chart —
  whether there is one plotting area a fit could stretch — while `getTopLevelProperties` runs last
  and knows the *size* it came out as. Only the second can drop a fit that a **step** per category
  has already settled: a bar chart as wide as its bars has a width of its own, and stretching it to
  the surface would contradict the step. Where one direction is stepped and the other is not, the
  fit survives along the other — `getFitType(inverseSizeType)`. This engine ran one merge and
  neither rule, so such a chart asked Vega for both at once; one specification in the wild corpus
  differs for that. Three more rules of the same pair were missing: a `"container"` size on a
  composition is *discarded* rather than fitted, since a grid has no one area to fill; a theme's
  `config.autosize` is read between the container default and the chart's own, which then overrides
  it property by property; and the `resize` an axis oriented by a parameter needs is added only
  where nothing else settled the sizing, which is the one branch `getTopLevelProperties` reaches
  under `autosize === undefined`.

- **A domain's sort is settled where the domains are merged.** Every view a shared scale is built
  from contributes a domain carrying the sort its own encoding asked for, and Vega takes one sort
  for the whole scale — sorting the parts and concatenating them is a different answer from sorting
  the union. `mergeDomains` therefore collects the contributors' sorts and gives up what a union
  cannot express: an aggregate other than `count`, `min` or `max` has no running answer across
  several datasets, and sorts that disagree are settled by the natural order rather than by
  privileging one of them. This engine kept both, so a scale shared by two layers came out asking
  Vega to total a column *across* two tables, and a disagreement came out as a sort inside each part
  of the union — which sorts the pieces. Two specifications in the wild corpus differ for that. Two
  contributors that name the same column and differ only in their sort are also **one** domain, not
  a union of two, and a single stated aggregate among them outranks the `min` a plain
  `"descending"` expands into.

- **A scale and an axis are read by asking them for the properties scales and axes have.** Upstream
  walks `NON_TYPE_DOMAIN_RANGE_VEGA_SCALE_PROPERTIES` and `AXIS_COMPONENT_PROPERTIES` and asks the
  stated block for each, so a block holding anything else is never looked at. This copied the
  block's own keys and forwarded them — the third and fourth time that shape has been found here,
  after the mark's and the legend's property lists, and it fails the same way: a denylist cannot be
  finished because what it has to exclude is every word nobody has written yet. What the wild corpus
  carries is words from **older versions**, a `rangeStep` inside a scale (Vega-Lite 2) and an
  `axisWidth` inside an axis (Vega-Lite 1), and one `{"scale": {"legend": false}}` — a legend
  property misplaced inside the scale. Vega reported `PARSE_UNKNOWN_PROPERTY` for all three.

- **A brush's two signals per channel are named from one set of claimed names.** `signalName` takes
  the *data* name from the field and the *visual* one from the channel, claims the data name first,
  and appends the first free counter to a name already taken. So the `_1` is not a property of the
  visual signal: a brush over columns called `x` and `y` gives `br_x` to the data and `br_x_1` to
  the pixels, while a brush whose **y** reads a column called `x` gives `br_x` to the x channel's
  pixels and `br_x_1` to the y channel's data. Comparing each projection's two names to each other
  caught the first shape and not the second, so such a chart had two signals of one name. The scale
  trigger also spelled the pixel name out by hand, so it inverted the *data* signal and compared an
  extent with itself — the brush kept its pixels while the scale under it moved. Two specifications
  in the wild corpus differ for that. A selection **bound to the scales** names its signals from the
  same join, and cleaned the field alone: a column called `2020_21` starts with a digit, so the name
  came out `grid__2020_21` where upstream writes `grid_2020_21`.

- **A tooltip's lines come out in the order JavaScript iterates an object's keys.** `tooltipData`
  collects them into a plain object keyed by the caption, and both the tooltip and the chart's
  description read it back with `entries(data)` — `Object.keys`, whose order is *not* insertion
  order: a key that is the canonical decimal form of an **array index** comes first, in ascending
  numeric order, and everything else follows as written. A column called `2020` is such a key, so a
  chart of yearly columns describes itself starting with the years however its encoding was written;
  two specifications in the wild corpus are tables with a year per column. `01`, `-1` and `1.5` are
  not indices — a leading zero, a sign and a fraction each make the key an ordinary string — which
  is what makes this a rule about the canonical form rather than about looking numeric.

- **A view inside a nested layer pushes its bound-scale state outward, as a plot of a concatenation
  does.** `vlSelectionResolve` knows nothing about bound scales, so in a chart of several views the
  state is reassembled from what each view pushes into an empty signal declared above it —
  `model.parent && !isTopLevelLayer(model)`, where a *top-level* layer is one whose members are
  drawn in the chart's own group. A view drawn by itself and a member of a single layer at the root
  push nothing; everything else does, and a **nested** layer is what a layer of layers and a
  composite mark both are. This did it for a concatenation and a trellis only, so a nested layer
  whose members pan and zoom their own axes was missing both the outer declaration and the
  `push: "outer"` on its own signal. Two specifications in the wild corpus differ by exactly those
  eight signals.

- **An `identifier` survives only where new rows were made.** `RemoveUnnecessaryIdentifierNodes`
  keeps one whose parent is a table, an aggregate or a parse — the three steps after which a row is a
  new row with no identity of its own — and removes every other, upstream writing one at the head of
  each flow and taking it out again there. It tells where a **fork** has moved: a chart that joins
  against the table it also draws from gets a named point on that table, and `MergeOutputs` then
  hangs the drawing's own steps below that point, so the identifier at their head is no longer on
  the table. This kept it, and the extra transform was the only difference in two specifications of
  the wild corpus.

- **A swatch takes the mark's opacity as it stands, and only where that opacity is truthy.** `const
  opacity = getMaxValue(encoding.opacity) ?? markDef.opacity; if (opacity) { out.opacity = {value:
  opacity} }` — so a mark saying `"opacity": "1"`, a string a hand-written specification may well
  hold, gives a swatch drawn at that string, where reading it as a number answered nothing and left
  the swatch undrawn; and a mark drawn at **zero** has no swatch opacity written at all rather than a
  swatch drawn at nothing. `point: "transparent"` on a line is the second case, the overlay being
  `{opacity: 0}` and its legend the line's own key. Two specifications in the wild corpus are each
  one of the two.

- **A composite mark's parts are named by their position among the parts actually drawn.** Upstream
  builds the layer array from the enabled parts and every name follows the array, so a box plot with
  its box switched off has its median at `layer_1_layer_0`, taking the box's place rather than
  keeping its own. This wrote the names out by hand, so a part switched off left a hole and every
  dataset, signal and mark name below it was one index too high. Two specifications in the wild
  corpus switch a part off that way. The two *groups* keep their indices even where one comes out
  empty; `outliers: false` is the one exception, and it is upstream's — with no outlier layer the
  whiskers are the first group and every name below loses a level.

- **A trellis's caption is written the way the column is typed, and the way its header says.**
  `assembleLabelTitle` reads a `format` and a `formatType` off the header chain and hands them to
  `formatSignalRef` — the same function a tooltip line goes through, whose third arm is `format ||
  channelDefType === 'quantitative'`. This engine had the bucketed and temporal arms and not the
  number one, so a grid split by a *measured* column captioned its cells with the raw value where
  upstream writes `format(…, "")`; three specifications in the wild corpus. A stated format pulls
  any column into that arm however it is typed, the specifier falls to `config.numberFormat`, and a
  **custom** format type is the first arm of all — it calls the function the page registered rather
  than `format`, with a specifier only where there is one to pass.

- **A band scale's range is a step only where the size it is measured against is one.**
  `getDiscretePositionSize` is the specification's own `width` where it states one and the theme's
  discrete size otherwise, and `defaultRange` returns `{step}` only when that answer *is* a step. So
  a document sizing every plot with `config.view.discreteWidth` — or with `width`, its older name —
  has said how wide a band chart is: the scale runs the whole way across rather than one step per
  category, and there is no `«scale»_step` signal at all. 21 specifications in the wild corpus
  differ on this key alone. The specification's own size still outranks the theme, a stated
  `{"step": …}` staying a step however the theme sizes the plot.

- **`config.view.width` and `config.view.height` size a plot, as the names those properties had
  before the continuous and discrete sizes were told apart.** Both of upstream's readers ask for
  them first — "get width/height for backwards compatibility" — and this read only the newer names
  on the continuous side, so a theme written against an older Vega-Lite had its charts drawn at the
  default 300. Eight specifications in the wild corpus size themselves that way. The discrete reader
  answers a **number** where the theme states one and `{step: …}` only otherwise, so a themed
  discrete size replaces the step arithmetic entirely — every strip in the document is that deep,
  with no `«scale»_step` signal to compute it from — while the specification's own `width` still
  outranks the theme either way.

- **A theme naming the side a legend sits on decides which way it runs.** `getDirection` is
  `legend.direction ?? legendConfig[…] ?? defaultDirection(orient, legendType)` with `orient` being
  `legend.orient || config.legend.orient || 'right'`, so `config.legend.orient: "top"` turns every
  key in the document horizontal — and a ramp's length follows the width rather than the height.
  This read the channel's own orient alone, so such a chart came out with its keys stacked
  vertically along the top edge; four specifications in the wild corpus. Two quirks are reproduced
  rather than repaired: `legendType` is `'symbol'` or `'gradient'` and both are truthy, so the
  ternary always reads `gradientDirection` and `symbolDirection` is never consulted at all; and
  `config.legend.direction` takes no part in the direction measured here, settling only what Vega
  draws from its own config block.

- **A condition that states no value is still a rule, and falls to the mark's own.** `wrapCondition`
  builds one value ref per condition and spreads whatever the reference function answers into it —
  `{test: conditionalTest(c, …), ...conditionValueRef}` — and for a non-position channel that
  function carries the mark's own value as its default. So `{"condition": {"test": {"param": "p"}},
  "value": 0}` reads *"whatever the mark draws it at while the box is ticked, and invisible
  otherwise"*, which is how a chart hides its labels behind a checkbox; where the mark has no such
  default the ref is the test alone. This dropped a condition it could get no value out of, so the
  rule came out as the unconditional arm by itself and the checkbox did nothing. The default is the
  mark's own property, then the theme's block for that mark type, then the faded 0.7 `initMarkdef`
  writes onto a point-like mark — and the unconditional arm ends at the same value, `wrapCondition`
  building both with the one function. Two specifications in the wild corpus are written that way.

- **An axis property the theme states in a block Vega knows is left off the axis.** `config.axis`,
  `config.axisX` and `config.axisBottom` all go out in Vega's own config block and Vega applies them
  from there to every axis at once, so writing a *derived* value onto this axis as well would settle
  the property for it alone — and settle it with a default. A theme asking for `labelOverlap: false`
  was overruled by the `true` this compiler had worked out. The **Vega-Lite-only** blocks are the
  other half: `config.axisQuantitative` and its per-direction twins are named after a kind of scale
  rather than a place, Vega has never heard of them, and their values are therefore written onto the
  axis instead. That is the axis half of the legend rule above. One arm is still not ported —
  `propsToAlwaysIncludeConfig` has the theme's value written out even from a Vega block, where this
  compiler writes its own derived one.

- **A legend property the theme states is not written onto the legend at all.**
  `parseLegendForChannel` guards every property it sets with `if (explicit || config.legend[property]
  === undefined)`: `config.legend` goes out beside the chart in Vega's own config block and Vega
  applies it from there to every legend at once, so writing a *derived* value onto this legend as
  well would settle the property for it alone — and settle it with a default. `"config": {"legend":
  {"title": false}}` therefore came out with every caption still drawn, the derived caption
  outranking the theme that had turned captions off. A value the specification stated on the channel
  is explicit and still wins, and for a caption that includes one written on the definition rather
  than in its `legend` block. Two specifications in the wild corpus turn their captions off that
  way.

- **A name derived from a model's own is a variable name.** `getName` puts the whole joined string
  through `varName` — `varName((this.name ? `${this.name}_` : '') + text)` — and it is how every
  dataset, signal, scale and mark group is named, so a chart called `Amount Bar Chart` has a layer
  called `Amount_Bar_Chart_layer_0`. This joined the parts and left them, and a chart whose name held
  a space or a hyphen came out with names Vega cannot read as identifiers: a trellis's bands and the
  dataset its headers are titled from, a concatenation's plots, a composite mark's parts, and the
  expression a selection stores its unit under. `this.name` itself is *not* cleaned — `spec.name ??
  parentGivenName` — so the `unit` a selection records is the name as written, spaces and all, which
  is the other half of the same rule.

- **A `field` is read as JavaScript reads it.** It is a string in the grammar and nothing upstream
  checks that: the name is spelled into a template — `` `${expr}["${channelDef.field}"]` `` — and
  into `vgField`'s regular expressions, both of which coerce whatever they are given. So `"field":
  ["2021"]` names the column `2021`, `["a", "b"]` names one called `a,b`, and a number or a boolean
  names itself. This read the property as a string and answered nothing for anything else, which
  makes the definition not a field definition at all: the channel had no scale, and a map coloured
  by a column written that way was drawn in one flat colour. Two specifications in the wild corpus
  write the array form. An object is still refused rather than coerced, `[object Object]` being a
  column no table has.

- **`"parse": {"«field»": null}` says *do not* parse a column, and takes the implied parse with it.**
  The stated `parse` belongs to the parse node rather than to the source — `format = data.format ?
  {...omit(data.format, ['parse'])} : {}` — and the node decides where its work lands: back onto
  `format.parse` where it sits directly under the source, into a formula where a transform stands
  between. This copied a url's `format` across whole, so a `null` entry reached Vega as an
  instruction to parse a column *as null*. The null is not merely dropped either: it is kept in the
  ancestor's record so nothing below adds a parse for that field, and only then left out of the
  node, so a temporal column told not to be parsed is not parsed at all. Three specifications in the
  wild corpus write one.

- **A trellis's stated `bounds`, `align` and `center` outrank the defaults computed beside them.**
  `assembleLayout` is `{padding: spacing, ...this.assembleDefaultLayout(), ...layout}`, where
  `layout` is `extractCompositionLayout(spec, 'facet', config)` — so `"bounds": "flush"` gets it,
  however firmly the default says `full`. A crossed grid was reading none of them and two
  specifications in the wild corpus were drawn with the wrong bounds.

  A crossed grid also *lifts* `align` and `center` per channel: an alignment written on the `row`
  channel becomes `{"align": {"row": …}}`, an object that **replaces** whatever the chart itself said
  rather than filling in the other side, with row before column. And because the lifted properties
  are spread after the chart's own, a property on the facet channel outranks the chart's — a wrapped
  facet had that precedence the other way round.

- **A wrapped trellis's heading is styled by its header's `title…` properties.** `assembleTitleGroup`
  ends with `assembleHeaderProperties(config, facetFieldDef, channel, HEADER_TITLE_PROPERTIES, …)`,
  exactly as each cell's caption ends with the `label…` half of the same table. This wrote the
  heading's text and offset and nothing else, so a trellis sizing or colouring its heading — or a
  document setting `config.header.titleFontSize` to size every heading at once — was drawn with the
  default. Three specifications in the wild corpus differed for it.

  The two maps are the same thirteen properties under two prefixes and are now one table. The cell
  caption's half was missing `labelOrient` and `labelPadding`, which are the two that *move* a
  caption rather than restyle it, and the padding was being overwritten by the built-in default of
  ten rather than standing instead of it.

- **A tooltip line reads the column as written, not the column the aggregate wrote.**
  `addLineBreaksToTooltip` spells the definition's own field into the expression —
  `${expr}["${channelDef.field}"]` — and for an `order` channel that *counts* the rows there is no
  field to spell, so the description Vega is given reads `datum["undefined"]`. This read
  `datum["__count"]` instead, which is the sensible thing and not what upstream emits. Reproduced
  rather than repaired: the reason the discrete form is reached at all is that `initFieldDef` gives
  an `order` definition no type, and `add` in `tooltip.ts` falls back to the main channel's — which
  for an `order`, held as an array, is undefined. Two specifications in the wild corpus write an
  order that way.

- **The controls a chart is driven by come out in reverse order of declaration.**
  `inputBindings.topLevelSignals` *unshifts* a signal for each of a selection's projections —
  `signals.unshift({name: sgname, …})` — and `assembleTopLevelSignals` walks the selections in
  declaration order, so the last parameter's control is written first and a selection projecting
  onto two fields writes the second one first. `bindLegend` unshifts the same way. This wrote them
  in declaration order; Vega renders bound inputs in the order it is given them, so a reader looking
  down a column of drop-downs saw them in the wrong one. Four specifications in the wild corpus
  differed for it.

- **A legend one layer switches off stays off for the merged legend.** `parseLegendForChannel` builds
  a component for a disabled legend rather than none, and records its `disable` as *explicit*
  whenever the channel wrote a `legend` at all — `legendCmpt.set('disable', disable, legend !==
  undefined)`. `mergeLegendComponent` folds that property like any other, so a layer writing
  `"legend": null` takes the **merged** key away rather than only its own share of it. Dropping the
  disabled component instead let the other layer's legend stand: four specifications in the wild
  corpus drew a key their first layer had switched off, one of them captioned `gender, t, t` — the
  three layers' titles joined. The rule cuts both ways: a layer writing `"legend": {}` says
  explicitly that its legend is *not* disabled, and brings back a key `config.legend.disable` had
  switched off.

- **A table two models name is written out with a `format` block, whatever it comes to.** `parseRoot`
  runs for the root and for every model that states its own `data`; where it finds a source already
  standing it assigns `mergeDeep({}, model.data.format, existingSource.data.format)`
  unconditionally, and that is `{}` when neither says anything. So two layers reading one table
  leave an **empty** format behind where one layer leaves none at all — Vega ignores it, and a
  comparison against upstream does not: 14 specifications in the wild corpus differed on that key
  alone, five of them on nothing else. The merge reads the specification's own block rather than the
  source node's stripped copy, so it also reinstates a `parse` the node had taken off an inline
  table. A model that states no `data` never calls `parseRoot`, and a `lookup` reading the same
  table reuses the source without merging.

- **The scales come out in `SCALE_CHANNELS` order rather than in the order the encoding was
  written.** `parseUnitScaleCore` walks that list and fills a dictionary keyed by channel, and
  `assembleScales` reads it back in insertion order; the list is `x, y`, then the polar positions,
  then the offsets, then every non-position channel in `UNIT_CHANNELS` order. This walked the
  encoding instead, which agrees for every chart that writes its channels where they belong and
  parts company the moment one is **moved** — a pie whose slice is written as an `angle` is read as
  `theta` at the place the angle was written, and came out with its colour scale before its slice's.
  `Channels.SCALE_CHANNELS` itself had `theta` and `radius` last and was missing `time`, which went
  unnoticed because it had only ever been read as a set.

- **A channel the mark has nothing to set from is dropped from the encoding.** `initEncoding` drops
  four kinds before anything else reads one: a channel `markChannelCompatible` says the mark has no
  use for — a `text` on a line, a `shape` on a bar, a position on a `geoshape`, a second edge on a
  mark that draws a point rather than a span — a `size` that *aggregates* on a `line`, which is one
  path of one thickness; a `color` beside whichever of `fill` and `stroke` that mark would have
  painted with; and an offset nested inside a **continuous** position, there being no band to offset
  within.

  Dropping them is not cosmetic: a channel that stays groups an aggregate, names a scale of its own,
  and appears in the chart's spoken description and its tooltip. A `line` whose shared layer states
  the `text` its sibling label draws described every point by a column the line does not show. 11
  specifications in the wild corpus differed for that family of reasons.

  An `angle` on an `arc` is read as `theta` — the slice, not the rotation of a glyph that has none —
  and the rewrite has to run **first**, since an `arc` supports no `angle` and a compatibility check
  running before it would drop the very channel that carries the chart.

- **An error bar's own channels now ask its summary for what they aggregate.** `errorBarParams`
  hands the encoding to `extractTransformsFromEncoding` before anything is drawn from it, and the
  measures that walk finds are the *first* entries of the summary — `[...oldAggregate,
  ...errorBarSpecificAggregate]` — with the channel rewritten to read the column the summary writes.
  This left the request on the channel, so a tooltip asking for a mean made the part view summarise
  the summary, grouped by the interval's own bounds. The channel also carries the title it was asked
  by, so such a line reads `Mean of Body Mass (g)` rather than `mean_Body Mass (g)`.

  Two details of the upstream walk decide the answer. `forEach` spreads a **list** channel, so every
  entry contributes its grouping or its measure — but the rewrite writes the *channel*, so only the
  **last** entry is left standing and a two-column tooltip over an error bar reads one line; where
  that last entry asks for nothing derived, upstream writes the list back whole instead, aggregating
  entries and all, and the part view really does summarise twice. Both are kept as upstream has
  them. The `bin` arm of that walk is still not ported: a bucketed channel of an error bar is
  carried through as written and groups the summary by the raw column.

- **A legend's label expression is applied to the merged legend, and no longer costs the swatch.**
  `assembleLegend` destructures `labelExpr` off the component and applies it at assembly. The place
  matters: a line with a point overlay is two layers, and only the point's legend has a swatch
  encode, so an expression applied per layer let the line's `{labels: …}` reach the merge first and
  the point's `{symbols: …}` was dropped behind it — the swatch lost the overlay's white fill.

  Moving it uncovered a second fault in the same function. Upstream removes a scale channel from
  the swatch with `delete out[property]`, **in place**, leaving the rest of the encode alone; this
  rebuilt the whole `encode` from the swatch, so a legend whose labels carry an expression lost them
  the moment a scale channel was dropped from its swatch.

- **The last four readers of an encoding now spread a list channel too.** `forEachFieldDef` and
  `reduceFieldDef` spread an array before they call, so a `tooltip` naming four columns is four
  definitions to every pass that walks the encoding. The same shape had been fixed in five separate
  places; these are the four that were left, found by sweeping for the pattern rather than waiting
  for a specification to hit them: a `bin` on such an entry is compiled, a `sort` array gets its
  index column, an `aggregate` makes the view aggregate, and `isAggregate` sees it — so a scatter
  whose tooltip asks for a mean is no longer faded as though it had overlapping points.

- **An instant bucketed on one entry of a list channel is bucketed.** `TimeUnitNode.makeFromEncoding`
  folds the encoding with `reduceFieldDef`, which spreads an array before it folds, so a `tooltip`
  naming four columns is four definitions. Reading only the channel's own definition left the
  transform unwritten, and the tooltip then read a column no step in the flow produces — an empty
  line where a date should be.

- **The stack is computed before its order is aligned with the colour domain.** `UnitModel`'s
  constructor runs `this.stack = stack(mark, encoding)` and only then
  `alignStackOrderWithColorDomain()`, which may write an `order` channel of its own — so `stackBy`
  was settled without it, and the `_«field»_sort_index` column that rule adds is not one of the
  stack's own dimensions however much `order` counts as a non-position channel. A stacked **area**
  is where it shows, `stackby` being the `impute` transform's groupby: counting the sort index
  filled each colour's missing values per index instead of per colour. An order channel the
  specification wrote still contributes, having been there when the stack was computed.

- **`config.title` survives, holding its subtitle properties.** "Subtitle part can stay in
  `config.title` since header titles do not use subtitle" — the paint has become the `group-title`
  style, the placement the `group-subtitle` one and the six non-mark properties went onto the title
  directive, and these seven stay for Vega's own title to read. This consumed the whole block, so a
  theme setting `subtitleFont` had nowhere to say it and the subtitle was drawn in the title's face.

- **`config.font` and `config.title` reach the styles they name.** `initConfig` lifts `font` out of
  the configuration and merges `fontConfig(font)` in its place — `text`, `guide-label`,
  `guide-title`, `group-title` and `group-subtitle` — *under* everything the specification wrote.
  Vega has no top-level `config.font`, so a theme naming one reached the renderer with the font
  where nothing reads it and the whole chart was drawn in the default face. `config.title`
  contributes a `group-subtitle` style as well as a `group-title` one, from
  `pick(titleConfig, ['align', 'baseline', 'dx', 'dy', 'limit'])`: a chart that moved its title
  fifty units across had left its subtitle at the origin, under nothing.

  Every style block now **merges** over what these contribute rather than replacing it, which is
  what `mergeConfig` does — a `guide-label` that names a colour keeps the configured font beside it.

- **A Vega-Lite 4 selection tested *inside* a predicate is compiled.** `normalizePredicate` reads a
  condition's own `selection` **or** walks a `test` holding one, and
  `{"condition": {"test": {"selection": "brush"}, "value": 60}}` is the second arm — how Vega-Lite 4
  wrote a conditional value gated on a selection when it wanted a predicate rather than a bare name.
  Returning early for an entry with no `selection` of its own left the reference in place, and the
  condition was dropped for testing something Vega-Lite 5 has never heard of, so the chart lost the
  half of its encoding that responds to the pointer.

- **An empty format is no format.** `formatSignalRef` tests the format for *truth* — `format ||
  channelDefType(…) === 'quantitative'` — and `numberFormat` hands a stated `""` straight back, so a
  column with no type and `"format": ""` is read as text rather than run through `format()`. Writing
  `"format": ""` beside a real format on the entry that needs one is how a document says "leave this
  one alone"; testing only whether a format had been written turned such a column into
  `format(datum["Item"], "")`, which reads a word as `NaN`. A quantitative column still formats with
  an empty format, its type carrying that arm on its own.

- **The encoding says whether a plot is projected, and one projected member makes it the layer's.**
  `parseUnitProjection` runs `if (model.hasProjection)`, which is a `geoshape` mark or a geographic
  position channel and nothing else — a projection stated at the top of a chart does not make a plot
  drawing in `x` and `y` projected. Treating it as though it did put that plot's table into the
  `fit`, so a map layered under a scatter of ordinary positions was scaled to cover both. And a
  member with no projection does not stop the merge, so one map under such a scatter still has a
  *layer's* projection, named for the layer; requiring two projected members named it for the member
  instead, and the mark that reads it named the member's too.

- **A swatch takes the opacity the mark took.** By the time a legend reads it, the reduced scatter
  opacity is just `markDef.opacity`, which `initMarkDef` settles from *both* opacities — a mark
  stating its `fillOpacity` has answered the question, so its swatch is not faded either. The legend
  asked a narrower question than the mark: no `fillOpacity`, and the mark alone rather than the
  mark, its styles and the configuration. The two now ask through the same lookup rather than
  through two copies of it, which is what let them drift apart.

- **A plot that is a layer titles its group from one of its members.** `LayerModel.assembleTitle` is
  the same function whether the layer is the whole chart or one plot of a concatenation, so a
  concatenated layer whose caption sits on the member carrying the text mark is captioned by it.
  Reading only the plot's own title left a small-multiples chart untitled cell by cell — which is how
  Altair writes one.

- **A bucketed column reads as its span wherever it is read.** `formatSignalRef` works the far edge
  of a bin out itself rather than being handed one, so no caller has to say so. A `tooltip` written
  as a **list** goes through a different path here from the channels' own, and that path passed
  nothing — so a bucket in a tooltip printed its lower edge as a bare number where the axis beside
  it read `0 – 10`. A pre-binned column still needs its caller, its far edge being the secondary
  channel's own field.

- **An axis property one layer states settles the shared axis, whichever layer states it.**
  `mergeAxisComponent` folds a shared axis property by property with `mergeValuesWithExplicit`, and
  an explicit value beats a derived one; between two stated values the first still wins. Filling
  only the gaps is right for two derived values and wrong the moment one was asked for — a layer
  writing `"axis": {"grid": false}` lost to an earlier layer that never mentioned gridlines, whose
  **silence** became a decision because a quantitative position has them by default.

- **Every entry of a list channel breaks a composite mark's summary down by its own column.**
  `extractTransformsFromEncoding` walks the encoding with `forEach`, which spreads an array before
  it calls, so a `tooltip` naming four columns contributes four groupings. Reading only the
  channel's own definition summarised across all of them — an error bar meant to draw one interval
  per category drew one interval for everything. A box plot stays the exception, taking its tooltip
  out of the encoding before the grouping is read.

- **A repetition variable standing in a list channel is resolved.** `replaceRepeaterInMapping` maps
  over an array channel rather than passing it along, so `{"field": {"repeat": "repeat"}}` written
  as one entry of a `tooltip` resolves per repetition. This passed the array along, leaving the
  entry naming a column that is an object rather than a name — dropped for having no field, so the
  tooltip showed every column except the one the chart repeats over.

- **An offset of nothing is no offset.** `positionOffset` writes one only where the stated value is
  truthy, so a `"thetaOffset": 0` — what a chart written by a tool that always emits the key leaves
  behind — moves nothing and is not written. An offset written as an expression is an object, and
  objects are truthy, so it still applies.

- **A colour ramp follows the plot only where it lies along the measure it would follow.** A
  horizontal ramp is as long as the plot is wide when it sits above or below it, and otherwise
  simply the shortest a horizontal ramp may be — one *beside* the plot has no width to follow, and
  one placed by hand with `orient: "none"` has no side at all. A vertical ramp follows the height
  wherever it sits. This clamped in every case, so a ramp laid out by hand grew and shrank with a
  plot it is not beside.

- **A scale property one layer states settles the shared scale, whichever layer states it.**
  `parseNonUnitScaleProperty` folds a shared scale property by property with
  `mergeValuesWithExplicit`, and an explicit value beats a derived one; between two of the same kind
  the first still wins. This took the first layer's answer for everything, so a colour range listed
  on the **second** member of a layer lost to the first member's default scheme and the chart was
  drawn in category colours the specification had replaced. A `scheme` counts as stating the range,
  as do `rangeMin` and `rangeMax`.

- **A weekday written beside a year and a month is dropped, and no longer moves the date.**
  `dateTimeParts` deletes a `day` whenever the object holds anything else, before it reads any of
  the rest — upstream's comment is "day only works as a standalone unit", a weekday being a position
  in a *week* and the `day + 1` that places it arithmetic that makes sense only when nothing else is
  pinned. Carrying it there moved the date by a day: `{"year": 1900, "month": 1, "day": 1}` came out
  as the second of January. A date-time literal in a predicate also goes through `dateTimeToExpr`
  rather than its parts alone, which is what writes an instant marked `utc` as `utc(…)` instead of
  as local time; both were wrong in the same line.

- **A map is as tall as a continuous plot.** `defaultUnitSize`'s third arm is
  `model.hasProjection || model.mark === 'arc'`, and this had only the `arc` half of it. A chart
  drawn through a projection has no position scale on either channel, so it fell to the *discrete*
  size and came out twenty units deep — a strip rather than a map. `hasProjection` is a `geoshape`
  mark or a geographic position channel, so a point placed by latitude and longitude counts as much
  as an outline does.

- **A legend is read by asking it for the properties legends have.** `parseLegendForChannel` walks
  `LEGEND_COMPONENT_PROPERTIES` and asks the `legend` block for each entry, so a block holding
  anything else is never looked at. This copied the block's own keys and forwarded them, so a
  `labxelExpr` written for `labelExpr` reached Vega — which reported `PARSE_UNKNOWN_PROPERTY` two
  stages downstream and drew the labels untruncated. Three specifications in the wild corpus contain
  that exact misspelling. It is the same rule as the mark's and fails the same way: a denylist
  cannot be finished.

  A `disable` written **inside** the block is honoured with it. It is one of the properties read off
  the block, and `assembleLegend` answers nothing for a disabled component; dropping it as an
  internal without honouring it first left the key drawn.

- **A `timeUnit` transform reads its input as a date, above the transform rather than below it.**
  `parseTransformArray` inserts the parse before the transform node — "create parse node because the
  input to time unit is always date" — and only then records what the transform wrote. The order is
  the whole of it: `{"field": "ts", "timeUnit": …, "as": "ts"}` reads a column and writes it back
  under its own name, so taking the transform's output as derived took the parse with it and the
  bucketing ran over text. The parse that was emitted landed *below* the transform, where it parses
  the transform's own output.

- **Every entry of a list channel is parsed, not just the first.** `getImplicitFromEncoding` walks
  the encoding with `forEachFieldDef`, which iterates entry by entry — a `tooltip` naming four
  columns is four definitions — and reaches into a `condition` for its field. This read only the
  channel's own definition, so a tooltip's **second** nested field was never flattened into a column
  of its own and Vega looked for it under a name no row has, leaving that line of the tooltip empty.
  A date or a number in the same position went unparsed for the same reason.

- **An axis caption may be several lines.** `assembleTitle` passes a title through untouched unless
  it is an array that is *not* text — the list of field definitions a shared axis's merged titles
  are, which it joins with commas. A list of **strings** is already text, and Vega draws it one line
  per entry. This kept only single-string captions and dropped a list of lines entirely: four
  specifications in the wild corpus caption an axis with an arrow over a phrase, which is how a
  chart labels a direction, and came out with no caption at all.

- **A padding the theme sets to nothing is no padding; one the chart sets to nothing is a zero.**
  `getTopLevelProperties` spreads the configuration's top-level properties and then the
  specification's, and the asymmetry is upstream of that: a falsy `padding` does not survive the
  configuration merge, while the specification's is copied on a plain presence test. So
  `config: {"padding": 0}` reaches Vega as no padding — leaving Vega's own default of five — and
  `"padding": 0` on the chart reaches it as a zero. This took the theme's as written, and put a
  `padding: 0` into five of the wild corpus's charts that upstream leaves alone.

- **A scale keeps only the properties its type has.** `parseScaleProperty` asks
  `scaleTypeSupportProperty` of every property it is given, derived or stated, and drops the rest
  with a warning — a `base` belongs to a logarithm, an `exponent` to a power, a `constant` to a
  symlog, and the ends of a domain and a `clamp` need a continuous domain to be the ends of. The
  gate existed here but half of upstream's cases were missing from it, and the pass that copies
  *stated* scale properties wrote them straight into the component, going round it entirely. A
  `{"zero": false}` on a temporal scale therefore reached Vega, which has no zero on a time scale;
  fourteen of the wild corpus's specifications state a `base` on a scale that is not a logarithm.

- **A title of no words is no title.** `assembleTitle` guards everything it does with
  `if (title.text)`, and the empty string is falsy, so `""` produces nothing. This wrote it out and
  reserved the space above the chart for a heading that says nothing — `""` being what a
  specification written by a tool that always emits the key leaves behind.

- **Only a derived grid comes off the second of two independent axes.** Two sets of gridlines across
  one plot measure different things and say neither, so upstream keeps the first — but its test is
  `!axisCmpt.explicit.grid`, and a layer that writes `"axis": {"grid": true}` has *asked* for
  gridlines and gets them however busy the result reads. A `config.axis.grid` that happens to
  produce the same answer is not asking, `isExplicit` ending in `value === axis[property]`. This
  took them off regardless, so a dual-axis chart whose layers each asked for gridlines was drawn
  with one layer's.

- **An axis one layer switches off is switched off for the scale.** `parseAxis` keeps a disabled
  axis as a component rather than answering nothing, because `"axis": null` is an *explicit*
  decision and an explicit value beats every sibling's in the merge. This returned nothing for such
  a layer, so it did not contribute and the other layers put the axis back — a chart whose first
  layer draws its own time axis and whose later layers share the scale came out with an axis
  upstream does not draw.

- **A `description` channel says what a mark is read out as.** `description()` has four arms — the
  channel, the mark's own or the theme's, `config.aria: false`, and only then the summary assembled
  from every encoded field. Just the last was implemented here, so a channel written precisely to
  say what a screen reader should announce was ignored and the assembled summary spoken over it, and
  a `description` on the mark was dropped outright — it is kept out of the mark's own properties
  because it belongs here, and nothing then wrote it.

  The two stated arms come **before** the `config.aria` test, which had been at the top of the whole
  function. A chart that switches the accessibility tree off still gets a description it asked for by
  name; only the derived summary goes. A conditional description becomes a production rule like any
  other channel's.

- **A trellis's captions take their styling from the theme.** `getHeaderProperty` reads three places
  in order — the facet's own `header` block, then `config.headerRow`/`headerColumn`/`headerFacet`,
  then `config.header` — so a facet that writes no header block at all still takes the theme's. This
  read the facet's own block and gave up where there was none, leaving `config.header.titleFontSize`
  — how a document sets the type size of every trellis caption at once — with nothing to apply to.
  The wrapped facet's cell captions read the same chain.

- **`align`, `baseline` and `theta` belong to a mark made of words.** Every mark compiler hands
  `baseEncodeEntry` an `ignore` argument, and across all thirteen of them these three are the only
  entries that differ: `text.ts` says `include` and the other twelve say `ignore`, a mark that is
  not words having nothing to anchor. This applied only the arc's `theta` exception and forwarded
  the rest, so a hand-written `{"type": "line", "align": false}` reached Vega as a channel a line has
  no use for. `radius` is nobody's exception and still goes out on any mark.

- **A `sort` upstream does not recognise orders nothing.** `domainSort` is a chain of arms — an
  array, a sort field, a sort by encoding, `"descending"`, then `ascending`-or-nothing — and
  anything failing all of them falls out of the bottom as `undefined`, leaving the domain in
  whatever order the data arrived. This had a default at the end of each arm instead: an unknown
  string became the ascending order, and an object with nothing in it became an `{"op": "min"}` over
  no field at all. Three shapes that turn up in hand-written specifications — `"-"`, `""` and `{}` —
  sorted charts upstream leaves alone, in seven of the wild corpus's specifications.

- **Every interval selection's brush guards a point pick, whatever it is bound to.** A click on a
  brush belongs to the brush rather than to whatever row lies under the drag, and upstream's guard
  asks a selection only its type. This also asked what it was bound to and excluded a scale-bound
  interval, on the reasoning that such a selection draws no brush and so has no rectangle to click.
  The reasoning is sound and the conclusion is wrong: `indexof` on a name nothing carries is always
  less than zero, the guard costs nothing, and upstream writes it. Six specifications in the wild
  corpus pan their axes while picking points — a scale-bound interval beside a point selection is
  the ordinary way to write that — and disagreed on the one signal that does the picking.

- **A mark that says how solid its fill is keeps the reduced scatter opacity off.** `initMarkDef`
  asks for both `opacity` and `fillOpacity` before applying the seven-tenths default that lets
  overlapping points read through each other, and either one answering leaves the mark alone — a
  mark that has already stated its fill would otherwise be drawn at `0.9 * 0.7`, fainter than either
  number. This looked only at `opacity`, and only on the mark itself, so eight of the wild corpus's
  scatters came out fainter than upstream draws them. Both are now read through the mark, its style
  blocks and the configuration alike. `strokeOpacity` is not one of the two and still leaves the
  default standing.

- **A facet channel carries its own `spacing`.** `getFacetMappingAndLayout` lifts `align`, `center`,
  `spacing` and `columns` off a facet definition, and `assembleLayout` then extracts the spacing and
  writes it as the layout's `padding`. So the gap between a trellis's cells may be stated beside the
  facet or on the channel that makes it, and this read only the first place, falling back to the
  configured twenty for the second — exactly as it once read `columns` in only one place. A crossed
  facet states it per channel, so a trellis whose rows name a gap and whose columns do not is a pair
  with the other side filled in from the theme.

- **`nice` follows a stated extent, not the mere presence of a domain.** Upstream suppresses the
  rounding for a binned field, an **array** domain, a stated `domainMin` or `domainMax`, and a time
  or UTC scale. Two of those five were wrong here, and the comment beside the code had upstream's
  rule written out correctly while the code did something else: it asked whether a domain had been
  written *at all*, which suppressed a `{"data": …, "field": …}` domain that upstream rounds — the
  bounds are not known until the data is read — and it never looked at the two ends, so a scale
  pinned to `domainMin: -1, domainMax: 7` was rounded past both of them.

- **A label's anchors are derived from the angle that gets written out.** `defaultLabelAngle`
  normalises what the specification wrote and hands *that* to `defaultLabelAlign` and
  `defaultLabelBaseline`, both of which read the angle as a position on the circle. This normalised
  it for the value it emitted and then compared the raw one, so a label at `labelAngle: -90` — a
  label at 270°, which is how a column of dates is usually written — satisfied neither arm of the
  baseline rule, fell through to `angle <= 45` (true of every negative angle) and was anchored by
  its top instead of through its middle, hanging a line below its axis. The alignment was wrong with
  it on the vertical axis. Ten specifications in the wild corpus turn their labels that way.

- **A key captioned with nothing has no caption.** `assembleLegend` strips a falsy title on the way
  out — `if (!legend.title) delete legend.title`, its own comment being "title schema doesn't
  include null, ''". This dropped only the `null`, so `"title": ""` was written out and reserved the
  space for a caption that says nothing. Eleven of the wild corpus's legends were captioned that
  way, from the channel's own `title` and from the `legend` block's alike.

  The rule stays at assembly, after the layers have been merged, because the caption is what
  `mergeValuesWithExplicit` settled between them: a layer stating `"title": null` has been explicit,
  and an explicit value beats a sibling's derived one, so one layer naming its colour `null` and
  another leaving it derived is one uncaptioned key. Stripping it earlier takes the key away and the
  merge fills the caption back in from the other layer.

  The three rules that read JavaScript truthiness — a disabled guide, a falsy caption and
  `extractTitleConfig`'s four spread properties — now share one helper rather than three copies of
  the same `when`.

- **A title written on one of a layer's members is the chart's title.** A layer's members are drawn
  in one group, so there is no child group for such a title to sit over — and rather than lose it,
  `LayerModel.assembleTitle` promotes it: "if title does not provide layer, look into children". The
  first member that has one wins, depth first, and a title on the layer itself outranks every one of
  them. A concatenation does not do this, its children having groups of their own. This dropped such
  a title entirely, and 14 specifications in the wild corpus — Altair's output, which writes the
  title on the layer carrying the text mark — came out untitled.

  Two smaller facts of the same function went with it. A title needs `text` to be a title, so a
  block of title properties with nothing to say is no longer written as an empty one; and `isText`
  accepts an **array** of strings as readily as one string, so a title over several lines becomes
  the title's `text` rather than standing as the title itself.

- **A chart's title reads the theme, and a wrapped facet's title is a composition's.**
  `assembleTitle` frames a **unit or layer** title to its plotting group, and gives a
  **composition** `anchor: "start"` instead — upstream's note being that a centred title "does not
  look nice" over a grid. A chart faceted by the `facet` channel was read as a unit where `row` and
  `column` were already read as compositions, so its title was framed to a plotting area the chart
  does not have.

  `config.title`'s six non-mark properties — `anchor`, `frame`, `offset`, `orient`, `angle`,
  `limit` — now reach the title directive. They are deliberately kept out of the `group-title`
  style because that is where upstream puts them, and nothing then wrote them anywhere, so a theme
  whose `config.title.anchor` is `"start"` produced a centred title with a group frame. The frame
  and anchor defaults read the assembled title, so a theme's anchor is as explicit as the title's
  own. A title's `encoding` also becomes an `encode.update` block rather than being passed through
  under a name Vega has no title property for.

- **A guide switched off with `false` is switched off.** `parseLegendForChannel` and `parseAxis`
  both settle it as `legend !== undefined ? !legend : legendConfig.disable`, so the question is
  JavaScript truthiness rather than a comparison against `null`. `"legend": false` is what
  specifications in the wild write — the documented spelling is `null`, and the schema does not
  admit `false` — and upstream honours it because `!false` is true. This compared against `null`
  alone and left the key with a legend beside it. An empty object stays truthy, which is what makes
  `"axis": {}` a guide with no properties rather than no guide.

  The second arm of the same line is the theme's: where a channel says nothing about its legend,
  `config.legend.disable` decides. The axis had honoured `config.axis.disable` all along. Together
  the two arms account for 25 disagreements in the wild corpus, 18 of them a chart's only one.

- **A rect-based mark's own `width` or `height` is its band size.** `getBandSize` settles the size
  before it looks at the scale at all, and `getMarkPropOrConfig` reads the mark's **Vega** name
  first — so `{"type": "bar", "width": 25}` is 25 wide, whatever its band or the configured band
  size would have made it. This looked for `size` and never for the Vega name, so every such mark
  came out at the configured band size.

  The alignment follows: upstream centres a mark whose band size is not *relative*, so a `rect` on
  a nominal scale with `"width": 20` is written `xc` with `band: 0.5` where one left to fill its
  band gets `x` and a bandwidth. A `{"band": 0.5}` is a fraction rather than a size and still takes
  the bandwidth path; a `width` in a **style block** is still not read, upstream looking a style up
  under the Vega-Lite name only. 25 specifications in the wild corpus stated a width on the mark.

- **A wrapped facet's cells are aligned only along a direction they can be.** `assembleDefaultLayout`
  starts from `align: "all"` and drops to `"none"` where the scale along a direction is each cell's
  own — the cells' plotting areas are then different sizes, and lining them up lines up nothing.
  A *crossed* grid is aligned regardless, which is what upstream's `!row` and `!column` guards say;
  a *wrapped* facet has neither, so either direction being independent is enough.

  This wrote `align: "all"` on every wrapped facet and never read the resolution. A stated `align`
  or `center` is now honoured as well: `getFacetMappingAndLayout` lifts them off the facet
  definition and `assembleLayout` spreads them after the default, so what a specification says
  outranks what was computed. 42 specifications in the wild corpus disagreed with upstream here,
  most of them for this reason alone.

- **A mark property Vega has no channel for is no longer forwarded to Vega.** `markDefProperties`
  walks `VG_MARK_CONFIGS` and asks the mark for each of the 57 properties Vega actually has, so
  anything else a specification wrote is never looked at. This engine iterated the *mark's own* keys
  and skipped a list of known Vega-Lite-only ones instead, which meant every word not on that list
  went out verbatim.

  A denylist cannot be finished, because what it has to exclude is every word nobody has written
  yet. In the wild corpus the word was `fontsize` — a misspelling of `fontSize`, which upstream
  ignores and this emitted as `"fontsize": {"value": 7.5}` into a Vega mark that has no such
  channel. A property from a later Vega-Lite, and a polar bound such as `theta2` on a mark with no
  polar bounds, were forwarded the same way and are now dropped for the same reason.

- **A stated colour domain orders a stack that says `stack: true`, not only one that aggregates.**
  `alignStackOrderWithColorDomain` adds a `_«field»_sort_index` column so a chart listing its colour
  domain is drawn in that order rather than merely having its legend in it. Upstream asks
  `this.stack` — the properties its own stack code computed — and this asked the encoding instead,
  approximating it as "a quantitative position that aggregates". A chart that stacks because it
  *said* so, with nothing aggregated, got no ordering: 62 charts in the wild corpus differed from
  upstream by exactly the one formula that costs.

  Two more divergences went with it. The direction reads the mark's **resolved** `orient` — which
  `initMarkDef` infers from the encoding — where this read the stated one, ordering a horizontal
  stack backwards; the 627-example gallery caught that on the first run. And an offset channel that
  already states a `sort` now falls through to the stack branch as upstream's `else` does, rather
  than ending the rule.

- **A `size` a rect-based mark cannot apply no longer moves it either.** Upstream honours `size` on
  a rect-family mark only where the mark has an orientation to apply it along — always for a `tick`,
  otherwise `horizontal` with `y` or `vertical` with `x` — and elsewhere logs
  `cannotApplySizeToNonOrientedMark` and uses the band. The size was already gated that way here;
  the **alignment** was not, so a mark that merely mentioned `size` was centred in its band. A
  `rect` on two discrete scales came out on `xc`/`yc` at half a band where upstream writes `x`/`y`
  across the band's width.

  Upstream's test is `!hasSizeFromMarkOrEncoding`, and that flag is set only where the size was
  actually used. Six of the ten smallest disagreements in the wild-corpus sweep were this one
  specification shape.

- **Vega-Lite 4's `selection` spelling compiles, instead of being ignored.** Vega-Lite 5 replaced
  `selection` with `params` and upstream kept the old spelling working; this compiler did not, so a
  selection it never saw produced no store dataset, no signals, no `interactive` on the marks it
  applies to and no cursor.

  In the wild-corpus sweep that was **237 charts matching upstream on none of them** — not slightly
  off, categorically absent — and every top-ranked difference in that sweep was a symptom of it.
  Those 237 now match at the same rate as the charts written in the v5 spelling, which is what says
  the gap was the spelling and not the selections.

  `SelectionCompat` is a port of upstream's `normalize/selectioncompat.ts` rather than an
  interpretation of it, and the port matters: an experiment against upstream's compiler suggested a
  straight `selection`→`param` rename, and reading the source showed **six** constructs and two
  wrong answers. A condition becomes a `test` holding a predicate, not a `param`; and `empty` is
  taken *out* of the select block and propagated to the predicates that test the selection. Bin
  extents, lookup sources, scale domains and logical compositions like `{selection: {and: […]}}` are
  the three shapes an experiment would not have found at all.

  Emptiness is resolved in two passes rather than by upstream's back-patching, which is equivalent —
  the value it converges on is the definition's, wherever it appeared — and is the only version that
  works on an immutable tree.

### Internal

- **The differential could not fail in three ways, and each is closed.** A channel upstream recorded
  as `NaN` agreed with any number: the comparison was `abs(wanted - got) > allowed`, which is false
  whenever either side is `NaN`, and a routing branch sent the reference's `"NaN"` spellings back
  into that comparison. `agree` is the guard now and replaces ten hand-written comparisons;
  reporting `opacity = NaN` for every mark was caught by none of 260 fixtures before it and by 196
  after. The comparison also walked only the **reference's** channels, so a value this engine
  invented was never examined; it walks this engine's now and reports by default, with an explicit
  table of what an omitted channel means. The harness's own placement arithmetic had to change with
  it — a world transform is applied per axis, as upstream's harvester does, so a `NaN` in `y` no
  longer costs a mark its `x`.

  `ChannelObservabilityTest` checks the result mechanically: for each of the **152** `(mark type,
  channel)` pairs the references carry, it perturbs this engine's value, both to another number and
  to `NaN`, and asserts the comparison reports it. And `symbol`, `arc`, `path` and `shape` — 36.4% of
  the corpus's marks — were compared by an axis-aligned box, which a circle and a square of the same
  size share. A second extent measured at 45 degrees is recorded on both sides; drawing every circle
  as a square was caught by one fixture before and by 109 after. Coverage is 13,177 of 14,089 such
  marks.

- **A blend mode, a cap and a join on the marks whose records left them out.** The comparison built
  a rect's, a symbol's and a path's record from a shared paint table and hand-wrote the other four,
  so a **blend** was compared on three mark types and not on a rule, a text, a line, an area or a
  group — and the reference's own record for a line or an area carried neither the blend nor the
  cap, the join or the mitre limit. A blended gridline agreed with a reference that says it is
  blended and drew as though it were not. Both sides record them now, and the comparison is
  **two-sided** for them: a blend this engine has and upstream does not is reported as loudly as the
  other way round, which is the asymmetry that hid this for as long as it existed. Two real
  differences fell out at once — a line's `strokeCap`, `strokeJoin` and `strokeMiterLimit` were
  dropped from this side's record entirely.

- **The schema sweep reaches a mark's own properties and its sixty encode channels.** It swept four
  guide families; it now sweeps six, and the widest of the two new ones is the channel table —
  `strokeCap`, `blend`, `aria`, `smooth`, `padAngle`, `cornerRadiusTopLeft` and the rest, most of
  which no chart in any corpus sets. Reaching them meant following the schema's *encoder value*
  shape, where a channel's enumeration hides behind `{"value": {"enum": […]}}` because a channel may
  equally be a field, a scale lookup or a signal; and keying the skip table by family, since a
  legend's `fill` names a scale while a mark's is a colour. 789 cases now, 771 of them rendered by
  upstream, and **all 771 agree**.

- **A stroke's details are inert on a mark with no stroke.** `addEncoders` puts every property a
  specification names on the item whether or not anything uses it, so a legend symbol given a
  `symbolDash` carries a `strokeDash` even where the legend maps a fill and has no stroke colour —
  and upstream's renderer strokes nothing with it. The harness read that as a difference; it now
  reads the detail channels as inert *without* the colour, which is still reported.

- **Two spellings the differential harness now reads as one value.** A `limit` of **zero** is
  upstream's own way of saying "do not truncate" — `item.limit > 0 && text.length ? truncate(…) :
  text` — and a `TextRun` here holds the same zero while the harness omits it, so `labelLimit: 0`
  was reported as a difference in four sweep cases and is a difference in no drawing. And `bolder`
  and `lighter` are **relative** weights: upstream writes them on the `<text>` element with none on
  any ancestor, so a browser resolves them against the initial `normal`, which is the 700 and 100
  this engine resolves them to at compile time. Both equivalences are asserted in both directions by
  `DifferentialEquivalenceTest` — the pair that means the same thing agrees, and a weight resolved
  to the wrong number still fails.

- **A sweep of the surface Vega's schema declares, rather than of the charts people draw.** The four
  corpora here — the 200 fixtures, Vega-Lite's 627 examples, 1981 specifications from GitHub, 63
  Deneb templates — all agree with upstream on everything they cover, which is the point at which a
  corpus of *used* features stops finding anything. None of them reaches a property nobody happened
  to set, or a value of it nobody happened to choose.

  `vega/build/vega-schema.json` is the list of those, and it is machine-readable.
  `scripts/property-sweep.sh` walks it and writes one small bar chart per (property, value) pair
  across `axis`, `legend`, `title` and `scale` — the same chart every time with one property changed,
  so a difference names its own cause — renders each with upstream, and `PropertySweepTest` reports
  the tally and the causes ranked by how many cases each affects. A property whose schema says too
  little to choose a value honestly is skipped **and counted**, with the reason, in the manifest.

  605 cases, 587 of them rendered by upstream, and **540 agree** on the first run. The 47 that do not
  are what the sweep is for: seven specifications this engine refuses outright where upstream draws
  one, and forty differences across `fontWeight`, `labelLimit`, `zindex`, `clipHeight`, `columns`,
  `symbolLimit`, `symbolDash`, the title's `dx`/`dy`/`orient` and the two `line-…` baselines. A
  measurement and not a gate, the same course the gallery and Deneb sweeps took.

- **A sweep of Vega specifications other people wrote.** `scripts/oracle.sh` renders the 198
  fixtures under `test-fixtures/specs`, and those are this repository's own: written to pin down a
  reading of Vega's semantics, one behaviour at a time, by the person implementing it.
  `scripts/deneb.sh` adds a different distribution — the 63 `avatorl/Deneb-Vega-Templates`, MIT
  licensed and pinned to a commit — where features combine in ways no fixture combines them and a
  layout depends on three transforms agreeing.

  They are Deneb templates rather than plain Vega, so four things are undone before either engine
  sees them, each in the open in `oracle-js/src/deneb-prepare.js`: rows are synthesised from the
  column declaration each template carries, since Power BI injects the table at run time;
  `pbiColor(n)` is replaced by the literal colour it returns, Deneb defining it and upstream Vega
  not; one template is JSON with comments; and `width`/`height`, computed from `containerSize()`,
  fall back to the size the template itself declares, there being no container headless.

  Seven templates are **not comparable** and are recorded as such rather than fudged. One needs a
  second Deneb function this corpus will not invent. Six use `vega-label`, which places labels by
  rasterising the marks and so needs a real canvas the oracle deliberately does not have — adding
  one would switch upstream's text measurement and move every reference in the repository. Worth
  saying plainly: `label` is the one transform here that no fixture uses, and it is the one that
  cannot be referenced, so this corpus adds combinations rather than transform types.

  **A measurement, not a gate**, which is the shape both Vega-Lite sweeps had until they earned the
  promotion. `check.sh` does not call this and the test skips when the corpus is absent.

  The first reading is **0 of 56**. The two largest causes are one root, confirmed against a
  minimal specification rather than inferred: a title property written as a **signal** is not
  resolved, so the colour falls back to the default — 54 templates — and a signal-valued `subtitle`
  produces no subtitle mark at all, the same 54. Written as literals both work. After that,
  `"reverse": true` on a scale, which this engine does not read at all, and a disagreement about
  `autosize: "fit"` that moves 37 scale ranges and the geometry under them. One template,
  `part-to-whole__voronoi`, this engine declines to draw and says nothing about why, which is its
  own bug.

- **A sweep of Vega-Lite specifications other people wrote.** The gallery sweep compiles the 627
  examples Vega-Lite ships, and those are upstream's own: written to demonstrate features, by the
  people who built them, in the version that shipped them. `scripts/vega-lite-wild.sh` adds a
  different distribution — 1981 charts collected from public GitHub repositories by
  `hyungkwonko/chart-llm`, MIT licensed and pinned to a commit — where schema versions are older,
  defaults are left unstated and features combine in ways no example demonstrates.

  **A measurement, not a gate**, which is the shape the gallery sweep had until it earned the
  promotion by going from 124 of 627 matching to all 627. `check.sh` does not call this and the test
  skips when the corpus is absent: a fresh corpus of somebody else's charts would paint every branch
  red for reasons unconnected to it. It reports a match rate and ranks the differences by how many
  charts each affects, which is the input to deciding what to fix.

  The first reading is **1273 of 1981, 64.3%**. Upstream refused none of them and neither did this
  compiler, so every one of the 708 differences is a real disagreement rather than an invalid input.

## 0.6.0

### Changed

- **A tap no longer draws the focus ring, and a host can style it or ask for it back.** Every click
  outlined the mark it hit, which reads as clutter and says "focused" about something the reader is
  looking straight at. The ring exists so that someone moving through a chart with **arrow keys** can
  see where they are, and that is now when it is drawn — the web's `:focus-visible` rule.

  Focus still *moves* on a tap, so arrowing on from a mark just tapped carries on from there rather
  than starting again; `InteractionState.focusVisible` is the new distinction between focus and a
  drawn ring. A host that wants the old behaviour — a kiosk driven entirely by touch, where nothing
  else indicates the current mark — sets `FocusRing(showsOnPointer = true)`, and the same type
  carries the ring's inset, width and colour. Setting `VegaChartController.focusRing` republishes, so
  a restyle shows while a ring is on screen.

  `FOCUS_RING_INSET`, `FOCUS_RING_WIDTH` and `FOCUS_RING_COLOUR` are gone from
  `VegaChartController`; they are `FocusRing`'s defaults, which is one place rather than two.


- **The Android blend-mode limitation is filed as a settled floor rather than as pending work.** All
  sixteen CSS blend modes reach an Android canvas on API 29 and above, through `BlendMode`; below it
  `PorterDuff` has four of them and no arrangement of it produces the rest. With `minSdk` at 26
  there is nothing to implement on API 26 to 28 — closing this would mean raising `minSdk`, which is
  a product decision.

  `limit.permanent` exists so the open list is the honest one, and a platform floor sitting beside
  real gaps invites somebody to "finish" it. Nothing about the behaviour changes: the eleven modes
  are still reported rather than approximated, and `multiply` is still among them because Android's
  is modulate and vanishes over the transparent background a chart has by default.

- **The blend-mode row is pinned to a test rather than to scope.** It recorded that below API 29 the
  modes `PorterDuff` cannot express are reported rather than approximated, and stood on *scope*
  because the branch is gated on `Build.VERSION.SDK_INT` and this project has no way to run below
  29 — the emulator is far above it and there is no Robolectric.

  But the branch is not the claim; the **table** is, and a table is testable anywhere.
  `porterDuffFor` is now a pure function of the mode and `AndroidBlendModeTableTest` holds it on
  whatever device runs the suite. That leaves one scope entry in the whole document.

  Two things the row had wrong. It said "the eleven above `lighten`", and `multiply` is *below*
  lighten and is also refused — deliberately, and it is the one that matters most: Android's
  `PorterDuff.MULTIPLY` is modulate, which agrees with CSS `multiply` only where the destination is
  opaque, so over the transparent background a chart has by default it makes the mark vanish. The
  count of eleven was right; the description was not.

  `internal` is JVM-public, so the extracted function appears in the Android API snapshot under a
  mangled name. Recorded rather than worked around: the snapshot exists to make surface changes
  visible, and this is one.

- **A settled decision is no longer filed beside a gap.** 22 rows claim a limitation; 10 of them are
  decisions nobody should try to close — reproducing upstream's rotated-path bounds would put every
  hit target in the wrong place, implementing `labelBound` as documented would make this engine
  differ from upstream on every chart that sets it, and a reachable `eval` would be arbitrary code
  execution in a host process. `limit.permanent` marks those, with the reason, and the counts are
  printed on every run, so the open list is 12 rather than 22.

  The flag changes what is *reported* and never what is required: a settled row still needs a test,
  because the decision has to keep being true. Making it skip the pin check fails the self-test.

- **`known-divergences.json` no longer calls its entries bugs.** The header said "every entry is a
  BUG TO FIX", and when it was written that was true: eighteen were recorded, and the ones that were
  bugs were fixed. What is left is four differences that survived review twice. The exact-set
  assertion is unchanged, and still cuts both ways — an accepted difference that quietly becomes
  agreement is as much a surprise as a new one.

### Added

- **The focus ring carries a dash, and the demo lets you choose one.** A quieter ring is the thing a
  host most often wants to tune, and thinner or paler is the wrong lever: both lose the contrast that
  makes a focus indicator findable. A dash keeps it and simply reads as less of a border, so
  `FocusRing.dash` is what the demo's `Subtle` preset uses — same colour and thickness, standing
  further off, dashed.

  Four presets in the demo — `Default`, `Subtle`, `Hairline`, `Bold` — with a switch for whether a
  tap draws one, so the decision can be looked at rather than argued about. They are deliberately
  demo code and not the engine's opinion: the library draws one ring for the keyboard and leaves its
  appearance to whoever embeds the chart.

  `Hairline` is under the accessibility floor on purpose. This ring is what tells a reader moving by
  arrow key where they are, so it is an affordance rather than decoration, and WCAG's
  focus-appearance guidance asks for about two units at 3:1 contrast. Including a preset that misses
  it is how the floor becomes visible instead of asserted.


- **An unnamed group's own scales are compared against upstream.** The last surviving form of the
  row's original reason was "an unnamed group has no key to record it under". It has one, and it is
  the one the engine already gives it: `ScopeCompiler` has spelled an unnamed group `[i]` — its
  index among its siblings — since it was written, because a scope has to be recorded under
  *something*. `normalizeNestedScales` now builds the same spelling from the runtime.

  That took the recording from **14 group scopes to 59**, and every one of the 45 new ones matched
  upstream on the first run. Proved by mutation rather than by the pass: a range moved in one
  unnamed cell fails naming `[2][|"korean"|]`.

  Building the path from the runtime means taking the **guides out of the sibling list first** — the
  scenegraph interleaves an axis, a legend and a title among the marks and the specification does
  not, so `u-district-cuisine`'s group is third in `items` and third-of-three in `marks`. The guide
  test is upstream's own `getRole`, inverted: a role starting with `axis`, `legend` or `title`. A
  whitelist of known mark roles would have dropped a mark carrying a custom `role`, which a
  specification may write.

  **A position taken from the specification, not from an array of results**, which is what makes
  this safe where "pair them by subcontext index" was not: add a mark and both engines renumber
  together, because both are counting the same `marks` array.

  What is left is one shape, and it is narrower than what it replaces: a group with
  `from: {"data": …}` is drawn **once per row**, so several scopes share one path with no grouping
  value between them. The only thing telling two cells apart is the row each was drawn for, and
  pairing on that means agreeing on a canonical form for an arbitrary datum in two languages — where
  a key that fails to pair is a comparison that goes *silent*, which is worse than the honest gap.
  One such group in the corpus, and its cells' geometry is compared in full.


- **The Vega-Lite gallery is a gate, not a memory.** Vega-Lite ships 627 example specifications, and
  a sweep of all of them against upstream's compiler took the corpus from **124 matching to every
  one**, cause by ranked cause. Then nothing kept it there. The examples are not fixtures here,
  nothing about them was checked in, no script referenced them and no CI job ran them — so the
  largest surface this project had ever verified was protected by nothing, and a regression in any
  of the 503 that were fixed would have been invisible until somebody swept again by hand.

  `scripts/vega-lite-gallery.sh` fetches the examples from the source tarball at the version
  `oracle-js` has installed, compiles all 627 with upstream in one Node process, and
  `VegaLiteGalleryTest` compares them property by property. `check.sh` runs it before the Gradle
  gate — and **`--fast` does not skip it**, because compiling is a pure function of the
  specification, so no data is fetched and the whole sweep is a few seconds against the oracles'
  several minutes. That matters twice over: CI runs `check.sh --fast`, so skipping there would leave
  the gate unarmed in the one place it counts.

  Still nothing checked in, and now for a second reason as well as the first: taking the corpus from
  the pinned tarball means a version bump sweeps *that* version's examples rather than a copy
  somebody remembered to update, and the test asserts that the version swept is the version compared
  against. Because the corpus is absent on a fresh clone, the suite **fails** rather than skipping
  when it is missing — the vacuous-test lesson `scripts/vega-lite-oracle.sh`'s own header records,
  applied rather than repeated. Proved both ways: a mutated reference fails naming the example, and
  a removed corpus fails three tests and skips none.

  `examples/specs/normalized` is excluded. Those 183 files are what upstream's *normalizer* produces
  from some of the 627 — its own test data for a stage of its own pipeline — so sweeping them would
  report a corpus of 810 and compare this compiler against upstream's intermediate form. Found by
  the script counting recursively and disagreeing with the sweep.



- **A reader can adjust the interval an axis draws its data against.** The row said they could not:
  the accessibility actions move the **viewport** — the visual transform a pinch applies — and leave
  every scale exactly as the specification built it, so someone exploring a crowded region got
  bigger pixels and the same labels. A zoom does not change what an axis says.

  An axis drawn for a **continuous** scale now carries `AccessibleElement.adjustableScale`, and a
  host announces it with its platform's adjustable primitive — `.accessibilityAdjustableAction` on
  Apple, the scroll actions on Android. A swipe up and down narrows and widens the domain, and the
  ticks, the labels and every mark placed through the scale are recomputed against it.
  `VegaChartController.adjustScaleDomain` answers whether anything moved, so a host knows not to
  announce a change at the end of the range.

  **An adjustable element rather than a pair of actions**, deliberately. `Narrow x` and `Widen x` as
  chart actions would grow that flat list with the number of axes — eight entries on a two-axis
  chart, against three — and a reader rotoring through eight custom actions on every chart is worse
  served than one who swipes on the axis they are already standing on. Only the way *back* is an
  action, `RESET_DOMAINS`, since a reader who has adjusted two axes is not standing on either of
  them; it is separate from the zoom reset, because one reset for both would undo work nobody asked
  to lose.

  The interval reaches the scale through **`domainRaw`**, which is upstream's own door for a control
  choosing an exact interval: it short-circuits `zero`, `nice` and the three `domain*` limits, so
  nothing rounds it outwards. A specification's own `domainRaw` still wins — a chart whose detail
  panel is driven by a brush has already said what decides that scale.

  The step is taken in **range** space and inverted, rather than interpolated between the domain's
  ends. That is the difference between a step that is right for a linear scale and one that is right
  for every scale: it is geometric on a log axis and calendar-correct on a time axis, and it cannot
  produce a domain the scale could not have had — inverting any finite position of a log scale is a
  positive number, where widening about the arithmetic midpoint walks the low end to zero and off
  the scale. A band or point axis is not adjustable: it frames a list of values with nothing between
  them to narrow towards.


- **The SVG walk is checked against the scene it was given, on every fixture.** Two of the four
  walks over a scene are compared with each other call for call; the export was checked by nothing
  but its own tests, which is how the guard for an item that paints nothing went missing from it
  without a suite going red.

  Now that the selection is shared code, it can be asserted against rather than compared between:
  for each of the 198 fixtures, every `RuleNode` and every `TextNode` the scene says must be painted
  is counted against the `<line>` and `<text>` elements the document carries. Those two are exact —
  one element apiece — where a rect with rounded corners comes out as a `<path>` and a symbol and a
  path are indistinguishable, so counting the rest would be a weaker claim dressed as a strong one.
  2595 rules and 3792 labels, with floors under both so that a corpus which stopped compiling cannot
  read as agreement.


- **A faceted group's own scales are compared against upstream, one cell at a time.** The row said
  they could not be: "a faceted group resolves its scales once per cell, so there is no single scale
  of that name to compare". That reason has now been read too wide twice. It first came down for a
  group drawn **once** — half the nested scales in the corpus. This is the rest of it, and the
  premise turns out to be about the **key** rather than about the data: upstream keeps one
  `subcontext` entry per cell, each holding that cell's own resolved scales, and "no single scale of
  that name" only means there is no single *name*. There is one per cell.

  It is the group's name plus the cell's **facet key** — `site[|"Waseca"|]`, the `groupby` values
  that made it — written the same way on both sides. Nine more cells over `barley-trellis` and
  `facet-trellis`, and every one matched upstream exactly on the first run.

  A facet key rather than a cell index, deliberately: both engines build their cells into an array
  and pairing by position mis-pairs the moment either reorders, which is a comparison against the
  wrong cell and worse than none. And only the `groupby` values go into it — a facet's datum also
  carries `count` and whatever `facet.aggregate` measured, and keying on a measurement would turn a
  disagreement about that measurement into a pair that silently does not match, the comparison going
  quiet at exactly the moment it has something to say.

  What is left is an **unnamed** group, for the reason it always was: there is no key to record it
  under. `NestedScaleCoverageTest` now pins that instead, and asks for every cell rather than merely
  for the group — one key would satisfy "recorded" while still letting one cell stand in for all of
  them, which is what the old reason was right to refuse.

- **A signal handler declared inside a group fires for events in that group, and in no other —
  including a faceted group, once per cell.** Two shapes were refused by name: a **bare `scope`
  selector**, which named no mark and so had nothing to narrow it, and a **faceted group**, whose
  path names one scope per cell rather than one scope. Both were reported rather than left silent,
  because a group's handler quietly widened to the whole view fires on every event in the chart.

  What was missing was the answer to "which group is this event in", and upstream's answer turns out
  not to be the obvious one. `parseSelector` gives every selector written inside a subscope the
  source `scope`; `parseStream` then appends the filter `inScope(event.item)` to it; and `inScope`
  walks the **hit item's ancestors** looking for the group's own item. So it is item ancestry, not
  containment of the group's rectangle — the two disagree in both directions, on a press over an
  unfilled group's background (inside the rectangle, on no item, upstream does not fire) and on a
  mark overflowing an unclipped group (outside the rectangle, still the group's, upstream fires).
  `SceneHitIndex` already carries that chain on every hit, so this costs nothing and removed a
  whole-scene walk that a first cut at it had added.

  It applies to a selector that **names a mark** as much as to a bare one, which is the half that
  would have looked like it worked: every cell of a facet holds a mark of the same name, so
  `@box:mousedown` matches in all of them and only the scope tells them apart.

  Underneath, a group nested inside a faceted one recorded `cell/inner` from *every* cell — one key,
  last cell winning. A press in the first cell fired nothing at all, and a press in the second moved
  a signal the first cell's marks were also drawn from. The compiler now compiles a cell's contents
  under that cell's own path, and the binding walk carries concrete scopes instead of the shape the
  specification has.

- **A `field` or a conditional in a guide `encode` is honoured, and the warning that said otherwise
  is gone.** The row claimed they could not be, because "the guide's own datum does not exist until
  the guide is laid out". That is wrong about the ordering: an axis label's datum is
  `{index, tickIndex, value, label}`, every field of it known when the ticks are computed — probed
  against upstream before anything was changed.

  Worse, three of the five channels the parser warned about **already worked**. `AxisBuilder`'s
  `strokeFor` has resolved the stroke family per tick since it was written, and the parser reports
  without folding, so it left the raw block in place for the builder to read. The warnings said
  those channels "were ignored" while the engine drew them correctly — false in the direction that
  costs a reader most, telling them their chart would not work when it already did.

  What was genuinely missing was a label's own **fill, weight and size**: `labelStyle` was resolved
  once for the axis rather than per tick, so a conditional colour fell back to the default for every
  label. `labelStyleFor` fixes that, and the label's fill is now read per tick like the lines'
  strokes.

  `guide-encode-datum` is a new fixture and it is what makes the claim checkable rather than
  reasoned: a label coloured and bolded from its tick's value, a gridline blackened and thickened at
  one tick, a dash pattern and an opacity that vary per tick, a tick capped differently at the last,
  a domain width from a `field`. Every channel now listed as datum-resolved is exercised there —
  nothing is claimed that a fixture does not prove.

  A channel with **no** per-item path, such as a label's `angle`, genuinely is dropped and is still
  reported. `SubsetIsReportedTest` now asserts both halves, on `angle` for the report and on the
  five per-item channels for the silence, so the two cannot drift into agreeing.

- **A scale declared inside a named group is compared against upstream.** The row read
  `Not compared`, on the grounds that "a faceted group resolves its scales once per cell and there
  is no single scale of that name to compare". That reason is sound and it covers only *faceted*
  groups — half the nested scales in the corpus belong to a group drawn **once**, and each of those
  has exactly one scale of its name. They were excluded by a reason that did not apply to them.

  `normalizeNestedScales` reads them from upstream's own `subcontext`, keyed by
  `subcontext[i].group.mark.name`, and records a group's scales when its name identifies exactly one
  subcontext. `FixtureDifferentialTest` then checks their domain, range, bandwidth and ticks the way
  it checks a top-level scale's. Five scales across two fixtures now compare where none did: the
  detail and overview panels of `overview-plus-detail` and the three histograms of
  `crossfilter-flights`. All five match.

  Keyed by **name** rather than by upstream's subcontext index, deliberately: pairing by position
  would mis-pair the moment a mark was added, which is the same reason node ids are unusable for
  comparison in this harness. The nested scales go into a key of their own rather than beside the
  top-level ones, so a group's `yscale` cannot come to shadow the chart's.

  `NestedScaleScopeTest` becomes `NestedScaleCoverageTest` and now says which of the three shapes
  each group in the corpus falls into — named and singly drawn, faceted, or unnamed — rather than
  asserting that none of them is compared. Only 2 of the 199 committed references changed, because
  the key is emitted only when there is something in it.

- **A `{"events": "keydown"}` handler fires.** `fireSignalHandlers` mapped only the pointer family,
  so a specification writing one got a chart that compiled, drew and never updated from the
  keyboard — and a signal that never updates looks exactly like one whose expression is wrong.

  It is a **view** stream rather than a `window:` one, which is what makes it deliverable at all:
  upstream's own `Events` list in `vega-scenegraph` binds `keydown` on the view element beside
  `pointerdown`, so this is not the window family this engine reports it cannot dispatch.

  `event.key` answers in the **DOM's** vocabulary rather than this engine's enum — `ArrowRight`, not
  `ARROW_RIGHT` — because that is what a `KeyboardEvent` carries and what every specification
  written for the web already reads. `keyCode` comes with it, deprecated in the DOM and still worth
  carrying since a chart written any time in the last fifteen years may read it, along with the four
  modifier flags so a handler can tell a plain arrow from a shifted one. A `filter` on the stream
  works, which is the idiom a specification actually uses to pick out one key.

  `keyup` and `keypress` are on upstream's list too and are **refused by name**: a host reports one
  `ChartInputEvent.Key` per press with no phase, so nothing here distinguishes a release from a
  repeat. Producing a `keyup` for a press would be worse than producing none, and the diagnostic
  names the selector that does work.

  With this, `KeyboardTraversalLimitTest` is gone rather than narrowed again — every limitation it
  held is closed, traversal in the previous change and this one now. Its one remaining assertion was
  a guard rather than a claim, that a key touches no hover and no viewport, and it moves to
  `KeyboardTraversalTest`. The keyboard row loses its limitation entirely.

- **A chart that pans and zooms offers an accessible way to do both.** The row read `Planned` — "the
  accessibility tree exposes activation and nothing else" — so a reader could reach every bar in a
  chart and never the view they were drawn in. Panning and zooming were gestures and only gestures.

  `VegaChartController.accessibilityActions` offers zooming in, zooming out and resetting the view,
  each labelled in the chart's own locale, and `perform` runs one and says whether it did anything.
  They belong to the **chart** rather than to any mark, which is why they are not on
  `AccessibleElement`: the scene builds that tree and does not know it has been panned. A host
  attaches them to the chart's own node — `AccessibilityNodeInfo.addAction` on Android,
  `UIAccessibilityCustomAction` on Apple.

  An action is offered **only when invoking it would do something**. Zooming is withdrawn at each
  limit and the reset only appears once the view has moved, because an action a reader triggers to
  no effect is worse than one that was never there — they have no way to tell which they met. A zoom
  is anchored at the middle of the surface, since a reader has no pointer to anchor it at, and then
  goes down the gesture's own path so a chart cannot come to zoom differently for a reader than for
  a pointer.

  **What this is not** is domain adjustment, and the row is split rather than allowed to imply it.
  These move the viewport and leave every scale exactly as the specification built it; an adjustable
  *domain*, where a reader widens the range the data is drawn against and the ticks change with it,
  is a different feature and is pinned as absent by a test of its own rather than quietly folded in.

- **Keyboard traversal: arrows walk the marks, `ENTER` activates one, `ESCAPE` clears.** The order is
  the accessibility tree's, not the drawing's, so a keyboard reader and a screen reader cannot
  disagree about what is in a chart or what order it is in — including the summary that stands in
  for the marks of a dense one. `ENTER` and `SPACE` go down the same path a tap takes and emit the
  same events, because a specification that reacts to a click has to reach both halves of its
  audience.

  **`handleKey` returns whether the key was consumed, and that is the design rather than a detail.**
  A host that cannot tell has no way to avoid a **focus trap**, which is why this row said for so
  long that declining every key was deliberate. So a key is consumed only when it actually did
  something: TAB is never consumed in any state, an arrow at the end of the order is not consumed
  either — a d-pad carries on out of the chart the way it would leave any other widget — and
  `ESCAPE` is declined once there is nothing left to clear, so a reader can press it twice to
  dismiss the sheet the chart sits in. It is a method of its own rather than a return type added to
  `dispatch`, which would have broken every Swift caller.

  `KeyboardTraversalLimitTest` is rewritten rather than deleted, and the reason is worth recording:
  its old assertions used a chart whose rects carry no `description`, and a mark with no description
  is not focusable — so there was nothing for a key to move focus *between*, and the class would
  have gone on passing after traversal arrived while claiming traversal did not exist. It now uses
  described marks and opens with a test whose only job is to prove they are focusable. What it still
  holds is the narrower truth: a key fires no signal handler, so a `{"events": "keydown"}` handler
  compiles, draws and never updates.

- **The `label` transform is compared against upstream, which the row said was impossible.** It had
  read `Partial — not verified against upstream` since it was written, because `vega-label`
  rasterises the avoided marks through a canvas, `vega-canvas` answers null under Node, and
  upstream's own transform throws there: "so there is no reference to compare against".

  There is. `oracle-js/src/record-label.mjs` installs `canvas` for the run — the same trick
  `record-wordcloud.mjs` uses, and for the same reason it must stay out of `package.json` — and
  upstream places labels perfectly well. Six scenarios turn one knob each: four anchors and eight,
  a crowd that forces drops, the same crowd without avoiding the base mark, an offset wide enough to
  push labels off the surface, and marks large enough to fill the bitmap.

  **The text widths are recorded too, and that is what makes the answer mean anything.** Canvas
  changes upstream's measurement, and a label's width decides whether it fits, which decides its
  anchor and whether it is dropped at all — so replaying the placements without also handing over
  the widths compares typefaces and calls the result "occupancy". Measured that way first, the two
  engines disagreed on 6 of 48 drops and 9 of 40 anchors; measured with upstream's own widths, on
  **0 of 48 drops and 1 of 46 anchors**.

  That one is pinned by name rather than tolerated as a count, the way `known-divergences.json` pins
  the transform replays: in a crowd with the base mark not avoided, one label takes its second
  choice of anchor where upstream takes its third. A new disagreement fails the build, and so does
  fixing this one without deleting its entry. The transform still reports on every use that its
  occupancy is geometric, because a crowded chart can still differ — but the row now says by how
  much instead of saying it cannot be known.

- **`push: "outer"` is honoured: a signal declared in a group can write the enclosing scope's.** It
  is how a group hands a value back out, and Vega's `overview-plus-detail` uses it to move the
  detail panel from a brush on the overview. This repository's own Vega-Lite compiler emits it for a
  faceted selection, so it was a signal written by one half of the project and dropped by the other.

  The definition is **not** a signal of the group's at all — it names the outer one — so it is
  excluded from the group's own resolution. Resolving it there would make a fresh local copy, the
  group's marks would read the shadow, and the outer signal would sit at its declared value however
  hard the group was brushed, which is exactly what the old parse-time warning described.

  A handler on it therefore **reads inside and writes outside**: its update sees the group's own
  signals and scales, and the value it produces belongs to the enclosing scope. Both halves are
  asserted, because each fails silently on its own — reading outward evaluates
  `invert('xOverview', brush)` against a scale and a signal that are not there, and writing inward
  leaves the outer signal untouched. The signal cascade crosses the boundary too, since a pushed
  handler is usually sourced on `{"signal": ...}` naming one of the group's own.

  A `push` value that is not `outer` is reported rather than taken as `outer`: nothing defines one,
  and guessing which scope was meant is worse than saying nobody knows. Only `react` is left on the
  list of signal properties this engine cannot act on.

  **On `overview-plus-detail` specifically**, this does not finish the chart, and the test says so
  rather than implying otherwise. Pressing the overview sets `brush` to a degenerate pair and every
  handler that widens it — the drag and the pan alike — is sourced on `window:pointermove`. This
  engine draws on a canvas rather than in a page, so nothing dispatches a window event and it
  reports that; `span(brush)` is therefore zero and `detailDomain` is correctly null. The fixture
  brushes as far as the engine can take it, and the step that remains is the window stream rather
  than anything about group scopes.

- **A signal handler declared inside a group mark fires.** It never did, and Vega's own
  `overview-plus-detail` is exactly that shape — `brush`, `anchor`, `xdown` and `delta` all live
  inside its `overview` group — so brushing the overview changed nothing at all.

  Three things stopped it, and the third was the surprise. `publish` built its bindings from the
  top level only, so no binding existed. `ScopeCompiler.nest` resolved a group's signals with no
  pinned values, so a value a handler set had nowhere to live across the recompile that firing
  triggers — every change recompiles the whole specification here, so an unpinned value lasts until
  the next compile and no longer. And a handler declared in a group has source `scope` rather than
  `view`, because upstream attaches the listener to that group's own item; nothing mapped that, so
  the stream could never match an arriving event.

  Signals and their overrides are kept in **separate stores per scope** rather than one map keyed by
  a qualified name, because the namespaces are genuinely separate: a group may declare a `brush`
  while the chart declares another, and upstream gives each its own. Flattening them is how a
  group's brush would come to move the chart's. The update expression is evaluated in the group's
  own scope, signals and scales together, since `invert('xOverview', brush)` is both at once.

  Two shapes still do not fire, each now reported by name rather than left quiet. A **bare** `scope`
  selector — `{"events": "mousedown"}` inside a group — means "anywhere in this group", and
  narrowing it needs scene containment nothing here answers yet; it is refused with the selector to
  write instead, rather than widened to the whole view, which would fire a group's handler on every
  event in the chart. And a **faceted** group has one scope per cell, so which cell the event landed
  in is part of the question; that is reported against the group by name, since there is nothing the
  author can rewrite.

  The blanket parse-time warning that said group handlers never fire is gone, replaced by these two,
  which say what actually does not work.

- **What a group mark's scope resolved to is kept, under `CompiledSpec.groupScopes`.** A group's
  signals and scales have always been resolved — `ScopeCompiler.nest` does it, and the cell is drawn
  from them — and were then dropped, because nothing above could name them. That is the first half
  of why a signal handler declared inside a group never fires: there is no scope to evaluate it in,
  and nowhere for its result to go. Vega's own `overview-plus-detail` is exactly this shape, and
  brushing its overview changed nothing at all.

  Keyed by the group's `name`, since that is what a specification addresses it by — `@overview:
  pointerdown` names the mark — falling back to its index among its siblings when it has none. A
  faceted group records one scope per cell, `cell/cells[0]` and so on, because it genuinely resolves
  one per cell; collapsing those into a single entry is what would later make a brush in one cell
  write another's signal.

  The value is a `SignalScope`, which is already an expression scope carrying signals, datasets
  *and* scales. That matters for what comes next: `detailDomain`'s update is
  `invert('xOverview', brush)` — a scale lookup and a signal read in one expression, both of them
  the group's own — so a scope holding only the signals would evaluate half of it. The group's own
  scales are built *from* its signals and therefore after them, so they are joined back on with
  `withScales` at the point the cell is compiled.

  Nothing drawn changes; dispatch is the second half and comes next.

- **The three vocabularies a specification names by a single word are measured: 146 of 146.** A
  projection type, a time unit and an expression function are each reached by writing a word
  upstream defines, and none of the three is in Vega's schema. That made them the last place a gap
  could sit without anything going red: every other gate runs documented → code and asks whether a
  row's claim still holds, so a feature upstream has and this engine does not has no row to be
  wrong, no citation to dangle and no number to drift. Absence is what nobody reviews.

  `UpstreamSurfaceCoverageTest` runs the other way, upstream → code, deriving each inventory from
  the pinned install — `vega-projection`'s own table, the schema's `timeunitTransform` enum, and
  `vega-functions`' `functionContext` together with the `expressionFunction` calls beneath it — and
  then asking this engine for each name. The answer is 17 projections, 11 time units and 118
  functions, all accepted, with a ceiling of zero refused; `docs/upstream-coverage.md` carries the
  numbers beside the other three probes.

  Two things the writing of it found. Taking only the object literal reported sixteen of upstream's
  functions missing that are all implemented — the twenty view-dependent ones, `scale`, `data`, the
  `vlSelection` family, are registered by a second mechanism because each also declares a visitor,
  and a specification cannot tell the two apart. And probing each name with no arguments reported
  those same sixteen missing again for a different reason: the evaluator dispatches on name *and*
  argument count, so a zero-argument call to `geoShape` falls past its own branch. Each inventory
  therefore carries a guard on its own size, because a scrape that stopped matching would report
  perfect coverage of nothing.

- **`config` block coverage is measured too: 25 of 25.** Vega's schema does not describe `config` at
  all, so the inventory comes from the top-level keys of upstream's own default configuration, which
  is what a specification may write. That is a cruder source than a schema, so the scrape is guarded
  — a shape change that made it find nothing would otherwise report perfect coverage of nothing.

  This measures whether the block *name* is read, which is exactly what the row claimed was untrue
  of `config.range`, `config.group` and `config.projection`. Whether every property inside a block
  is honoured stays `ConfigTest`'s question, against upstream's own precedence vectors.

- **Vega-Lite coverage is measured, not described.** Six rows said `Partial` and then a paragraph of
  prose, which is safe — anything outside the subset is refused by name — but not checkable, and an
  unmeasured claim is the one that goes stale. `UpstreamVegaLiteCoverageTest` asks the compiler
  instead, deriving the inventory from the Vega-Lite schema in the pinned install: the channels of
  `FacetedEncoding`, the `Mark` enum plus the three composite marks, and the nineteen members of the
  `Transform` union. Nothing is hand-listed, so a version bump that adds a channel adds it here.

  The answer is **77 of 77** — all 41 channels, all 17 marks, all 19 transforms — and the ceiling is
  now zero refused, so a schema bump that adds something this compiler will not take fails rather
  than being absorbed into the word "partial". `docs/upstream-coverage.md` carries it beside the
  Vega numbers.

  Breadth, not depth: this says a construct is accepted rather than refused. Whether it emits the
  Vega upstream emits is `VegaLiteFixtureTest`'s question, answered property by property on every
  fixture. The rows say so in those words.

  Two runs of the probe reported four refused channels before it was trusted, both times because
  the probe's own specification was malformed — the `*Error` channels only mean anything on an
  `errorbar`, and an `errorbar` needs a continuous position of its own. That is the third time a
  coverage probe here has measured its own input; it is why the guard asserting an invented channel
  *is* counted comes with it.

- **A documented limitation now has to be pinned to a test.** `SUPPORTED_FEATURES.md` has had its
  status column generated from a run since #154, and the prose beside it has not — which is where
  the drift went. A row can claim a gap that no longer exists and nothing fails, because a run has
  nothing to say about a claim nobody made testable.

  `scripts/capabilities.py` gains the rule: a row whose status is not one of the fully-supported
  kinds must carry a `limit`, naming either a test method that **asserts** the limitation — one that
  goes red the day the gap closes — or a `scope` reason where there is no code path to test, listed
  on every run so the escape hatch stays visible and rare.

  It landed one stack ahead of its enforcement so the existing rows could be pinned a group at a
  time without a red gate on `main`, and `--selftest` exercised it from the day it arrived: an
  unwired rule that nothing checks is the very thing it exists to prevent. Four mutations were run
  against that self-test and each was caught.

  **Now enforced.** All 27 rows that claimed a limitation are pinned — 25 to a test that asserts
  it, 2 to a scope reason that says precisely why no code path exists. Applying the rule found
  **fourteen** claims that were false, every one of them understating the engine: interval
  selection, tooltip rendering, temporal colour ramps, `geopath` projections, banded legends,
  transform signal ordering, `config.range`, `config.group`, `config.projection`, signals in guide
  encode blocks, param-valued conditions, the description of a binned discrete field, `params`, and
  the direction of the curved-extent difference.

- **API:** `WordcloudTransform` joins the transform registry in `:vega-dataflow`. Additive.

- **The `wordcloud` transform**, which completes upstream's 51 documented data transforms.

  The layout is upstream's, ported: the sort, the archimedean and rectangular spirals, the board
  bitmap, the bitmask collision test, the bounding-box compaction rule, the blank-row trimming, and
  the order the random draws come off the generator.

  **It is checked to the pixel.** The reason this transform stayed unimplemented was that upstream
  decides collisions by rasterising each word through a canvas and reading `getImageData` back, and
  nothing in common Kotlin rasterises glyphs. That is a reason not to *reproduce* the mask; it is
  not a reason the layout cannot be verified. So the mask is recorded as an **input**:
  `oracle-js/src/record-wordcloud.mjs` runs upstream's own `cloudSprite` against the pinned
  `vega@6.3.1`, writes out each word's bits and where upstream then placed it, and `CloudLayoutTest`
  hands those bits back and requires all eighteen words at exactly upstream's coordinates. Every
  word's position depends on the board the words before it left, so one wrong bit moves all
  seventeen after it: it passes completely or fails obviously.

  Three deliberate mutations were checked against it and each was caught — resetting upstream's
  cumulative `seen` flag per row, assigning `last` before reading it in the sprite-shifting loop
  (JavaScript evaluates `(last << msx) | ((last = ...) >>> sx)` left to right, so the read comes
  first), and swapping the order of the two random draws.

  **What differs, and it is the mask alone.** A host that can rasterise supplies masks through
  `CloudSprites` and gets upstream's own packing. Everything else measures each word and treats it
  as a filled rectangle: same words, same sizes, same order, more air between them. Upstream's
  compaction rule — a word must *overlap* the bounds of what is already placed — is skipped in that
  case, because solid boxes cannot satisfy it and being asked to overlap while missing the ink is a
  contradiction. Measured before that was made conditional: one word placed of ten.

  Deterministic where upstream is not, since the generator is the chart's seeded `RandomStream`
  rather than `Math.random` — which is also what makes a word cloud comparable with anything.

- **API:** `ContourTransform` joins the transform registry in `:vega-dataflow`. Additive; nothing
  else in the surface moved.

- **The `contour` transform**, leaving `wordcloud` as the one of upstream's 51 documented data
  transforms that is not implemented. `contour` estimates a kernel density over point data and
  traces its level sets in one operator — superseded upstream by `kde2d` + `isocontour`, never
  removed, and still the spelling every specification written before that uses.

  It is a composition rather than an algorithm: `kde2d` already estimated the density and
  `MarchingSquares` already traced the isolines, both exact against upstream, so what was new is the
  wiring and the two decisions inside it. `zero` follows *which way in* was taken — folded into the
  extent for a grid given as `values`, not for one estimated, because a density estimate approaches
  zero at its edges and including it would put the lowest contour at a height nothing reaches. And
  the estimate is built with `counts: true`, which is upstream's `density2D()(values, true)` and the
  opposite of `kde2d`'s own default.

  That second one nearly escaped, which is worth recording. The flag scales the whole grid by a
  constant, and the thresholds come from that same grid's extent — so every contour lands in exactly
  the same place either way, with the same vertices, and a colour scale over `value` takes its domain
  from the same data and produces the same colours. The `contour-legacy` fixture compares 450 marks
  against upstream and passes with it wrong. `ContourTest` compares the level values themselves
  against upstream's, and they were out by a factor of 2.5.

- **Regular-expression literals.** `/pattern/flags` lexes to the same `VegaValue.Pattern` that
  `regexp()` builds, so `replace(datum.label, / #\d+$/, '')` — legal against upstream, whose parser
  carries `Invalid regular expression: missing /` in its own message table — is an expression this
  engine reads rather than refuses. They were excluded before `ktecma262` existed, on the argument
  that there was no engine to hand a pattern to, and the exclusion outlived the argument. (#153)

  The `/` ambiguity is resolved the way JavaScript resolves it, by the **preceding token**: a `/`
  divides when what came before it could end an expression and opens a literal when it could not.
  That rule is complete here because the language has no *word* operators — no `typeof`, no `in`,
  no statements — so an identifier is always a value and always means division.

  The literal is scanned to its delimiter and no further: escapes and character classes are
  honoured, because `/a\/b/` and `/[/]/` both contain a `/` that is not the end, and a line
  terminator in the body is refused so an unterminated literal cannot swallow the rest of a
  document. The **pattern** is not validated here — `ktecma262` compiles it, so `/x/q` comes back
  as `invalid regular expression flag 'q'` from the engine that would have run it rather than from
  a second grammar kept in step by hand.

  `TokenType` gains a `REGEX` entry, which is additive but will make an exhaustive `when` over it
  in consumer code incomplete.

### Fixed

- **The iOS UI tests declare the isolation they actually run under.** `XCUIApplication` and every
  query on it are `@MainActor`; `XCTestCase` methods are not. So each of the thirty XCUI calls in
  `AccessibilityUITests` reached a main-actor member from a nonisolated context, and Swift said so
  thirty times — `call to main actor-isolated initializer 'init()' in a synchronous nonisolated
  context` and six other shapes of the same fault.

  One `@MainActor` on the class, rather than thirty fixes at the call sites or one per test, because
  the isolation is a property of what the target is: a UI test drives an application through its
  interface, and that interface lives on the main actor.

  **Warnings today, errors later** — this is the diagnostic class that hardens as Swift's
  concurrency rules finish landing, so the build was going to break on it eventually. Worth knowing
  before anyone deletes the annotation: it is toolchain-dependent. Xcode 26.6 / Swift 6.3.3 reports
  none of these, and the CI runner's older Swift reports all thirty. Both are right about their own
  rules and the annotation is correct under either, which is why it is written down in the file.


- **A tooltip, a selection and a focus ring do not outlive the chart they name.** Tapping a stacked
  bar and then switching to the line chart left the tooltip sitting on top of it. `setScene` and a
  new specification both carried `InteractionState` across unchanged, and every field in it that
  names a mark — the hover, the focus, the selection, the tooltip and its anchor — pointed at a
  `SceneNodeId` from the scene being replaced.

  Now dropped by `InteractionState.forNewChart()` wherever the chart is replaced, on the same
  argument the dispatcher was already reset on: a latch belongs to streams that no longer exist, and
  so does a selection. **The viewport is kept**, which is the line between the two halves of that
  class: a pan and a zoom are a statement about the surface rather than about any mark, so they
  survive the recompile that carrying this state across exists for.

- **A hand-authored scene replaces the compiled chart, instead of being replaced by it at the first
  touch.** `setScene` published the scene and the hit index and left behind every field the
  specification path installs — `lastCompiled`, `loadedSpecJson`, the event dispatcher, the running
  timers, the scale fingerprints. Eight code paths then went on answering about a chart that was no
  longer on screen.

  Two of them put it back. `hoveredScene` reads `lastCompiled` for the base it applies a hover
  variant to, so the first **hover** after switching from a specification to a scene republished the
  specification's chart; and because `handleTap` hovers before it selects, a tap on a touch screen
  took that path before it ever reached the selection. `adoptContainerSize` is the other: it
  recompiles `loadedSpecJson` when a host reports a new size, so on a specification that reads
  `containerSize()` a layout pass alone was enough.

  **It reads as three faults and is one.** The hit index had been replaced and the scene had not, so
  the tooltip and the selection answered for the chart that was supposed to be there while a
  different chart was drawn underneath: a selection that will not clear, a tooltip in the wrong
  place, and a chart drawn outside the box it was given. Found by using the demo, which is the only
  place the two paths meet — the built-in charts are scenes and the pasted ones are specifications.

- **The Android canvas is checked against the scene it was given, the way the SVG export already
  is** (#244). `SvgWalkSelectionTest` asserts on the JVM that the export paints exactly what the
  scene says; the primary renderer had no equivalent, so the four guards in `paintsNothing` were
  taken on trust there.

  `AndroidWalkSelectionTest` counts by **intercepting the real `Canvas`** — a subclass that tallies
  `drawText` and `drawLine` and then delegates — so it is a statement about the renderer's own
  behaviour rather than about a parallel implementation of it. A hidden label, an invisible one, one
  with no text property and one with no usable anchor are put in front of it together with a label
  that should be drawn, and one call arrives. Stripping the guard back to `visible` alone paints
  four of the five.

  It runs where the other instrumented suites run: on a device, and in CI at API 26 and 36 through
  `instrumented.yml`.


- **A corner radius too large for its bar is clamped by the scene, so every renderer draws the same
  corner** (#245). The walk handed each target the raw `cornerRadius` and left the clamping to
  whatever received it. That is a divergence rather than a shortcut: `Corners.of` clamps the four
  radii as one group against `min(width, height) / 2`, which is `vega-scenegraph`'s rule, and a
  platform rounded-rectangle primitive applies its own — Skia scales all four by a common factor
  until they fit, which is the CSS rule and answers differently whenever the radii are unequal.

  On the `encode-channels` fixture that is a 50×39 rect asking for 40: the Android canvas and an
  exported SVG drew **19.5**, reading the clamped `RectNode.corners`, and Compose Multiplatform drew
  what Skia made of the unclamped 40. The Apple renderer's picture was right by doing the work again
  in its own target — and that is exactly what hid the fault, because the two walks are compared
  call for call and both were emitting the same wrong number.

  Both walks now read the scene's own answer, `RectNode.corners` and the new `GroupNode.paintCorners`.
  The goldens moved by one line, which is the bug.

- **`STATUS.md` contradicted `SUPPORTED_FEATURES.md` about three capabilities** (#231), and was
  wrong about all three. Its "what it still refuses" list named a selection parameter, geographic
  projections with the `geoshape` mark, and a facet `sort` naming a written-out list — each
  implemented since the list was written, and each described as refused. Three claims telling a
  reader their chart would not work when it already did, which is the direction this repository has
  now corrected four times over.

  The generated document said the opposite of the hand-written one about the same three
  capabilities, and nothing noticed: `DocumentedNumbersTest` guards STATUS.md's *numbers* and
  nothing guards its prose.

  So the present tense moved to `docs/capabilities.json`, where a limitation names a test that
  asserts it and `scripts/capabilities.py` refuses a row that does not. The one sort shape still
  refused — a facet `sort` **object naming no `field`** to aggregate — is pinned by
  `SubsetIsRefusedTest`, along with the list form that *is* honoured, so the two cannot drift into
  agreeing again. `STATUS.md` keeps what nothing else holds and what it is good at: the dated
  account of how each of those was reached.

- **Keyboard focus was invisible and unannounced on every host** (#227). `focusedNodeId` was written
  by `handleKey` and read by **no renderer** — not the Android canvas, not the SVG one, not Compose
  Multiplatform — and announced by no host either. Arrow-key traversal moved an invisible cursor: a
  reader learned where they were by pressing Enter and watching the selection change.

  A focus ring is drawn **into the scene** rather than by each host, for the reason the accessibility
  tree is built once — three renderers drawing their own is three chances to disagree about a thing a
  reader needs identical. Every renderer already draws whatever the scene holds, so it reaches all of
  them at once, the SVG export included. It is appended to the root rather than replacing the mark,
  so the mark keeps its own paint; it is non-interactive and carries no descriptor, so it is neither
  a hit target nor a second element for one mark.

  Its id is `SceneNodeId.Overlay`, **reserved**, and that took a bug to get right: a fresh
  `SceneNodeIdAllocator` gives `SceneNodeId(1)` — the first mark of every scene — so stripping the
  ring stripped a bar, and a chart lost a mark on hover.

  On Android the two notions of focus are joined the **other way round**. `ExploreByTouchHelper`
  claims the arrow keys to walk its own virtual views, so the engine's traversal never runs there and
  the platform's wins — which is the right outcome, since that is the traversal a TalkBack reader
  already knows. `onVirtualViewKeyboardFocusChanged` now tells the engine, through the new
  `focusNode`, so the ring follows the reader. Pushing the engine's focus *into* the helper was the
  first attempt and could never have worked, because the engine's focus never moves on that host.

- **Compose Multiplatform's accessibility caught up with the other two hosts** (#230). A mark there
  said its label and nothing else: Android sets `node.roleDescription` and Apple puts it in
  `accessibilityInputLabels`, so a reader on either hears "Total: 18, rect mark" where here they
  heard the label alone. Compose has no `roleDescription` property, so the two are joined the way a
  reader hears them anyway — TalkBack reads the description and then the role description, in that
  order, which is exactly this string.

  An **adjustable axis** works there too. The other two hosts have offered it since it was written
  and this one had not, so a reader could reach an axis and not change it. Named actions rather than
  a trait, because Compose has neither primitive: Android's scroll actions and Apple's
  `.isAdjustable` both let the system say "swipe up or down to adjust" in the reader's own language,
  and there is no equivalent here — so this is the one host the engine has to supply words for.
  `VegaCaptions.narrowAxisAction` and `widenAxisAction` exist for it, and Android uses them too,
  beside its scroll pair, for a reader walking a list of actions rather than swiping.

  `VegaChartController.locale` is public for the same reason `ChartAction` carries its own label:
  the wording a reader hears has to come from one place, and an adjustable axis has no carrier of
  its own.

  The dense-chart **summary trait** is deliberately not copied across, and the issue was wrong to
  list it: `AccessibleElement.isSummary` is consumed by iOS alone because only Apple has the trait —
  Android does not use it either. The summary *element* is announced by every host.

- **Compose Multiplatform had no keyboard path at all** (#229) — zero references to `ChartKey`,
  `KeyEvent` or `onKeyEvent`. So a specification's `keydown` handlers never fired and the engine's
  own traversal between marks was unreachable, on the surface most likely to be running on a
  desktop, where a keyboard is the primary input.

  `onKey` reports in the engine's own `ChartKey` vocabulary rather than the platform's, so the
  translation happens **once** in the renderer instead of once per host — a keyboard is no more a
  platform detail than a screen reader is. `ChartKey` and `Modifiers` moved to `vega-scene` for the
  same reason `ChartAction` did: that module depends on the scene layer alone.

  Asking for keys makes the chart **focusable**, because a Compose node that cannot take focus is
  offered no key event — and only then, since a node that takes focus changes how a surrounding
  layout traverses. A chart does not take focus when it appears, which would steal it from whatever
  the reader was using; a reader tabs to it. A key outside the set is not consumed, so a chart
  inside a form leaves the form's own keys alone.

- **`mouseover` never fired on Apple or Compose Multiplatform** (#228). `ChartInputEvent.PointerEntered`
  is what the controller turns into `pointerover` and `mouseover`, and only Android produced one —
  from `ACTION_HOVER_ENTER`. `ChartSession.hover(at:)` dispatched a **move** for every point, and the
  Compose Multiplatform `onHover` fires for an entry *and* for every move after it with the same
  shape, so a host had nothing to tell them apart. `@mark:mouseover`, which most highlight and
  tooltip specifications are written against, was inert on both.

  A browser's own order is what is kept: entering an element gives `mouseover` and then `mousemove`.
  Leaving and returning enters again. The exit needed nothing new — both hosts already report it.

- **The chart's own accessibility actions were wired on no host at all** (#226). Zooming, zooming
  out, resetting the view and putting an adjusted axis back are offered by
  `VegaChartController.accessibilityActions`, and `perform` runs one — and both were referenced
  *only by the controller's own tests*. The feature was built, tested and documented against
  `AccessibilityNodeInfo.addAction` on Android and `UIAccessibilityCustomAction` on Apple, and
  neither call was ever written. A reader could reach every bar in a chart and never the view they
  were drawn in.

  Now the Android View carries them on its own accessibility node, `VegaChartView` on Apple presents
  them with `.accessibilityAction(named:)`, and the Compose Multiplatform composable puts them on
  the chart's own node as `customActions`. Each is the same primitive in that platform's spelling.

  The Android action ids are declared as **resources**. That is the platform's guidance and not
  ceremony: the framework's own action ids are bit flags in a low range, and a hand-picked constant
  can collide with one a future release adds.

  **`ChartAction` and `ChartActionKind` moved from `vega-runtime` to `vega-scene`.** The
  multiplatform renderer depends on the scene layer alone — it paints a `Scene` and owns its
  semantics tree — so a type in the runtime is one it cannot name, which is exactly why the actions
  were unreachable from it. That layer is already where `AccessibleElement`, `AccessibilityTree` and
  `SceneNodeId` live for the same reason, and `VegaChart`'s `onActivate` already answers in it. The
  alternative was a second definition beside the first with a string bridging them, which is the
  shape `scripts/host-conformance.py` exists to prevent.

  `scripts/host-parity.py` gains a row for it, and its Android surface now includes the declared
  ids — `javap` records class members and a resource id is not one, so without that the seam had no
  marker on the one host that owns the whole thing internally, and a row with no marker is a row
  that cannot fail. The **pointer events** marker was also rewritten: it had been anchored to
  `onHover`'s callback and broke the moment two parameters were inserted between them, reporting a
  seam missing that was right there.

- **A brush could not be driven from any host.** `[mousedown, mouseup] > mousemove` is how every
  interval selection in Vega and Vega-Lite is written, and no surface could produce that sequence.
  The Android View dispatched a `mousedown` and a `mouseup` but never handled `ACTION_MOVE`, so a
  drag emitted nothing in between — `PointerMoved` was reached only from `onHoverEvent`, which fires
  for a pointer that is **not** pressed, so the one gesture that needed a move was the one that
  could not make one. `ChartSession` and the Compose Multiplatform composable exposed no pointer
  events at all: a drag arrived as `pan`, which produces no Vega event, because the viewport
  transform is this engine's own idea rather than something a specification asked for.

  So a chart that brushes compiled, drew and never responded, on all four surfaces. Now:
  `ACTION_MOVE` on Android, `ChartSession.pointerDown/Moved/Up` with `ChartGestures.pointer` on
  Apple, `onPointerDown/Moved/Up` on Compose Multiplatform.

  **A drag also has to be able to stop panning**, or the two fight. The viewport slides under the
  finger by exactly the distance the finger travels, so in the chart's own coordinates the pointer
  never moves and the brush selects a point — which is what the new Android test found on its first
  run, `[60, 60]` for a drag from 60 to 200. `panEnabled` on the View and the Compose wrapper,
  `ChartGestures` without `.pan` on Apple, `onPan = null` on Compose Multiplatform. The viewport pan
  is the one that yields because it is the one no specification asked for.

  On Apple the pointer events ride the **same** drag detector the pan uses, so asking for them
  claims no more of the touch than a pan already does: a zero-distance drag of its own is what made
  a chart inside a scroll view unscrollable (#124). The `mousedown` is emitted at `startLocation`
  once the slop is passed, so a brush anchors where the reader put their finger.

  `scripts/host-parity.py` now carries a row for each, which is the thing that was actually missing:
  it had no entry for pointer events, so a seam absent from **every** host was absent from the
  matrix too. Its own header is about two seams that were missing from a host while a table said the
  shape was deliberate; this was a third, and the table did not mention it at all.

- **The first drag of every brush was lost.** A `between` pair is a latch, and the dispatcher that
  holds it is rebuilt on every recompile with each gate starting closed — while a recompile is
  exactly what a fired handler causes. So in the standard brush idiom, an `anchor` set on
  `mousedown` beside a `brush` on `[mousedown, mouseup] > mousemove`, the press opened the latch,
  changed `anchor`, rebuilt the dispatcher, and threw the latch away before the `mousemove` it was
  meant to gate ever arrived.

  It hid because the failure depends on whether the opening event **changed** anything. A second
  drag from the same point sets `anchor` to the value it already had, changes no signal, rebuilds
  nothing and works perfectly — so a brush that had been dragged once looked right from then on, and
  only a drag starting somewhere new was silently dropped.

  Upstream never rebuilds its streams at all: a `View`'s dataflow outlives every signal update, so
  its latches do too. The open ones are now carried into the dispatcher that replaces the old one,
  and dropped on a new specification, which is the one time a drag genuinely should not carry over.
  This is the same lesson `startTimers` had already recorded **three lines away**, where restarting
  on every publish cancelled the running timers mid-flight.

  Found by verifying the audit's Q6, which asked whether *faceted* interval selections were broken.
  They are not — a faceted brush selects in its own cell and `push: "outer"` carries the cell's key
  back out — but every brush, faceted or not, was losing its first drag.

- **A label's turn and anchor are resolved per tick, and two false warnings are gone.** The row
  named `angle` as *the* guide encode channel with no per-item path — "it folds into `labelAngle` or
  it is nothing". Upstream has a path for it: `axis-labels.js` builds `angle: _('labelAngle')` into
  the label mark's own encode block and then extends it with whatever the specification wrote, so a
  conditional angle is resolved by the mark encoder exactly like a conditional fill. One line in
  `AxisBuilder` was still asking the axis instead of the tick, in a loop where `fill`, `fontSize`,
  `x`, `dx` and `dy` were already per tick.

  `align` and `baseline` were worse: the loop had resolved both per tick since it was written —
  `labelString(spec, "align", tick)` sits beside the `fill` the list already claimed — and the
  parser reported them as constants-only regardless. That is the same false direction this row was
  rewritten once before to remove: telling a reader their chart will not work when it already does.

  Found by asking the parser one channel at a time rather than by reading it, which is also how the
  first round was found. `guide-encode-datum` now turns one label and moves the anchor of two
  others, and matches upstream on all of it; reverting the angle line fails it naming
  `text/axis-label[3].angle: expected -45, got 0`.

  `SubsetIsReportedTest` now pins `font` and `lineHeight`, which genuinely have no per-tick path,
  and asserts that the three above are **not** reported — the list and the fixture are meant to be
  disjoint, and this is the third time a channel has been named in the wrong one.


- **A `between` pair wrapping another one is dispatched, in both of its spellings.** It was refused
  by name, on the grounds that honouring it means gating a gate and that "guessing at the ordering
  would be worse than saying so". Reading upstream rather than guessing shows there is **no ordering
  to get wrong**: `vega-dataflow`'s `between(a, b)` is a boolean set true by `a` and false by `b`
  plus a filter on it, and `parseStream` composes a nested pair as
  `stream.between(c, d).between(a, b)`. So an event fires when the innermost stream matches and
  every latch in the chain is open, each latch minding only its own pair. The chain is flattened to
  a list of gates and the gate watches are updated first — which is what a single pair already did.

  Resolving the chain is now the **first** thing `register` does, and that is the half that would
  have gone quiet. A wrapper carries a `between` and the stream it wraps and nothing that says what
  to listen to: the source, the type and the mark are all on the innermost stream. Every refusal
  below — timer, `window:`, `keyup` — was asking the wrapper and getting the defaults, so a gated
  `keyup` would have been registered and then never fired with nothing said.

  The object spelling `{"stream": {…}, "between": […]}` — upstream's `nestedStream` — was not parsed
  at all. `stream` was not a key the object form consumed, so a wrapper fell into the missing-`type`
  error and the handler was dropped. Reported, but as *"An event stream object needs a `type`"*,
  which tells an author to add the one thing a wrapper is correct to omit; following that diagnostic
  would have produced a stream that listens to everything.


- **A label with no usable anchor is left out by every renderer, not only by the SVG export.** An
  axis's `tickExtra` label scales a value its datum does not carry, so its position is `NaN` and
  upstream's own SVG has no element for it. One of the four walks knew that; the three canvas walks
  handed the platform a draw call at `NaN` instead. Nothing found it because nothing could: a draw
  call at `NaN` paints nothing, so the picture always agreed and only the work was wasted.

  Now the fourth clause of `paintsNothing`, so the answer is the same everywhere. Two labels across
  the fixture corpus, in `axis-placement` and `error-bars`. **A `NaN` position is not a position of
  zero**, which is the part worth keeping apart: `TextNode.bounds` deliberately measures such an
  item at the origin, because upstream's `anchorPoint` reads `item.x || 0` and `NaN` is falsy, so
  the label occupies a row in a layout it is never drawn in.

- **Every renderer asks one question before it draws an item, instead of four copies of it.** Four
  walks cross a scene — the Android canvas, the Compose Multiplatform target, the Swift one and the
  SVG export — and each carried its own guard for "this paints nothing". They drifted twice, and
  both times the copies that agreed hid the ones that did not.

  The first drift was found by `test-fixtures/scene-walk`, which compares two of the four: the Swift
  walk had no zero-opacity guard, so a label an axis had hidden was painted black, 43 text runs
  against 19. The second went the other way and nothing was watching it. Only those same two walks
  had the guard for an item that is **absent** — one carrying no text property at all, or no outline
  at all — so the Android canvas and the SVG export kept drawing them. In markup that is visible:
  `legend-discretizing` exported three empty `<text>` elements and `projection-families` twelve
  `<path d="">`, where upstream emits no element. Eight of the 198 fixtures carry such an item.

  `paintsNothing` in `vega-scene` is now the one copy, and all four walks ask it — Swift through
  `SceneKt.paintsNothing`. **Absent is not empty**, which is why this belongs beside the scene rather
  than in a renderer: an item carrying an *empty* label is a different item that upstream still
  emits, and asking whether anything would be drawn cannot tell them apart.

- **A timer stream declared inside a group mark ticks.** It never did, and said nothing about it.
  `startTimers` read the specification's **top-level** signals while `bindingsOf` beside it walks
  the group marks, so a group's `{"type": "timer"}` handler was bound to the dispatcher and then
  never dispatched to — nothing produces a timer event except the scheduler, and the scheduler had
  not been told. An animation declared inside a trellis cell simply stood still. Both now come from
  the same bindings, which also means a **faceted** group gets one live timer per cell rather than
  one shared across all of them.

  A timer is the one stream in a group that is **not** narrowed to it, and upstream says so by
  construction: `parseStream` builds a timer as `scope.event(Timer, throttle)` and then *replaces*
  the stream object with `{between, filter}`, dropping `source`, so the `inScope(event.item)` filter
  it appends to every other scope-sourced stream is not appended to this one. It has no item to be
  in scope of. What makes it the group's is only which scope its update reads and writes.


- **Gradient fills were compared nowhere at all — 20 of them, across 12 fixtures.** Two silences
  that cancelled out: `readReference` kept numbers and strings and let an object fall into an
  `else -> Unit`, and this engine's extractor answered null for any paint that was not a `Solid`, so
  no `fill` key was written either. The rect a legend ramp is painted on was compared all along;
  what is *inside* it was not. Every legend colour ramp in the corpus was in that blind spot.

  Both sides now produce the same shape — kind, coordinates, and stops as offset-and-colour — and
  the comparison checks all three. Colours are compared as **colours**, since upstream prints a stop
  as `rgb(r, g, b)` and a hex spelling of the same colour is the same colour. Extraction goes
  through one **exhaustive** `when` over the node kinds, so a node type added later is a build error
  rather than a channel that quietly stops being compared — which is precisely how this and the
  scale families were lost.

  Eighteen of the twenty match exactly. The two that differ do so by one unit in one channel of one
  stop, and it is a tie: both engines interpolate the *same* 31-colour `viridis` palette piecewise
  in RGB — vega-scale's `palettes.js` and this engine's `ColorSchemes` hold the identical hex string
  — and at offset 0.95 the stop falls exactly halfway along one segment, making the blue channel
  26.5 exactly. `interpolateColors` alone rounds that to 27, which is this engine's answer; a scale
  in a live view answers 26. Pinned by name rather than absorbed into the colour tolerance, which
  would have to widen to a whole unit and would then accept a genuinely wrong stop anywhere.

  A **boolean** channel is read too, which is only ever `clip` here: upstream recorded it and this
  side recorded the string, and they had never met.

  Mutation-checked: dropping a stop fails 24 fixture tests.

  One idea in this change was redundant and is recorded as such rather than kept: upstream's
  explicit `stroke: null` and `fill: null` looked unasserted, and are not — the `COLOUR_CHANNELS`
  sweep already reports paint this side invents where the reference has none.

- **`check.sh` covers the publication checks too, which were the last two CI had and it did not.**
  `verifyPublishedVariants` catches a declared target with no publication behind it, and
  `verifyCentralBundle` a publication missing from the bundle — both far cheaper on an ordinary run
  than on the one run that uploads it, which is why CI already had them.

  Found by listing the workflow's steps against this script's gates rather than waiting for the next
  red run: the same gap that cost three of them, in two more places. Both pass on `main` today and
  both take seconds, so there was never a reason for them to be CI-only.

  macOS only, and skipped by name elsewhere: Kotlin creates no publication for a target the host
  cannot compile, so on Linux they are *expected* to fail and say nothing useful. `check.sh` is now
  fourteen gates and there is no step in the workflow it does not run.

- **`check.sh` now runs the test-count gate CI had, which it did not.** The rule lived in a heredoc
  inside the workflow, and that was a hole rather than a detail: `check.sh` is what somebody runs
  before landing, so a rule only CI knows is a rule that lands broken.

  It did. A nested-scale comparison that skipped 195 of 198 fixtures passed all twelve gates here
  and failed CI's count step — twice, on two separate merges to `main` — before anybody read the
  workflow. Three red runs for a rule that was never available to the person who could have acted
  on it.

  `scripts/test-counts.py` holds it now and both callers use it, so the thresholds cannot drift: the
  per-module floors, the Kotlin/Native floor on macOS, and the ceiling of ten skips. Verified by
  putting the skipping assumption back, where the new gate exits 1 and names the class that did it.

- **The nested-scale comparison skipped 195 of the 198 fixtures, and CI was right to refuse it.** It
  guarded itself with `assumeTrue(reference.nestedScales.isNotEmpty())`, so every fixture with no
  scale inside a group reported a *skip* rather than a pass — and the workflow's "Say how many tests
  actually ran" step fails above ten, because a suite that assumes itself out of existence is the
  vacuous-test failure this repository keeps finding.

  A fixture with nothing to compare now passes over an empty set, which is what it is. That the
  corpus really does exercise the named, faceted and unnamed cases is `NestedScaleCoverageTest`'s
  assertion, where it is made once rather than once per fixture. The suite reports **zero** skips.

- **A channel this engine leaves out because it is the default no longer reads as a difference.**
  Upstream records a `strokeCap` or a `strokeJoin` whenever the specification **set** one, even to
  the default; this engine records one only when it *differs* from the default. Those two rules
  agree on every chart except one that explicitly writes the default — and there the comparison
  announced a difference neither engine was wrong about.

  Found while widening the `guide-encode-datum` fixture: a guide encode setting `strokeCap` to
  `butt` had upstream writing it and this side silent. The first response was to change the fixture
  to use non-default values on both branches, which made the failure go away without recording
  anything — so the fixture is back on the explicit-default case and the comparison now resolves an
  absent cap to `butt` and an absent join to `miter`, because that is what the absence means.

  The `strokeDetails` comment claimed the recording rule matched upstream's — "which is what
  upstream leaves absent" — and it does not. That is corrected rather than left to mislead the next
  reader.

  Deliberately a two-entry table. A channel added to it stops being compared wherever upstream
  states the default and this omits it, which is right for a cap and would be wrong for anything
  whose absence means "nothing was drawn".

- **A third of the corpus's scales were compared not at all, under a test that said they were.**
  `compareScales`'s `when (scale)` named `linear`, `band` and `point` and fell to `else -> Unit`, so
  152 of 466 recorded scales went straight past it — no domain, no range, no ticks — while
  `FixtureDifferentialTest` ran a case called "scale domains, ranges, bandwidth and ticks match
  upstream". The continuous families are compared now: **343 of 466**, up from 314.

  Found by pulling on a smaller thread. A time scale's ticks recorded as `[{}, {}, …]` in every
  reference, because `canonicalNumber` hands a `Date` back untouched where the domains beside them
  went through `scaleValue` and came out as epoch millis. Fixing the recording meant the ticks could
  be compared — which is when the `else -> Unit` came to light.

  Enabling them found two genuine differences, both fixed rather than tolerated:

  - **A time domain kept fractional milliseconds.** Upstream's is a pair of `Date`s and a `Date`
    holds an integer, so a `padding` landing between two milliseconds is truncated there: upstream
    records `1779154036363` where this produced `1779154036363.6365`.
  - **A twelve-hour local axis stepped twelve absolute hours across a daylight-saving change**,
    where upstream steps eleven real ones. `steppedDays` already implemented d3's filtered offset
    for days, and a comment beside it said sub-day steps did not need one because "the tick table
    only ever uses hour steps that divide 24" — true in UTC, where the grid repeats daily, and false
    the day the clocks go forward: twelve hours after local midnight is local 13:00, and every tick
    after it is off the grid. The `local-time-dst` fixture produced eight ticks where upstream
    produces nine.

  The ordinal and sequential-colour families followed, taking it to **448 of 466**. An ordinal
  scale's domain and range compare directly — a scheme that wrapped a colour early, or a domain in
  the wrong order, moves colours the mark comparison only notices where a mark happens to exist —
  and colours are compared as *colours* rather than as text, because upstream records a scheme in
  the hex it was given and an interpolated endpoint in the `rgb(r, g, b)` its interpolator returns.

  Two things that surfaced there. An ordinal scale's **grown** domain is what upstream records, so
  the comparison reads `effectiveDomain` rather than the declared list; reading the wrong one
  reported four values against two on `scale-domain-implicit`, where the marks had always matched.
  And a sequential colour scale's **range** is deliberately not compared: upstream's `scale.range()`
  answers the interpolator's two endpoints where this engine keeps every stop of the scheme — 31 for
  `viridis`, 64 for `turbo` — which is a difference of representation rather than of behaviour, and
  the colour the scale actually produces is compared wherever it is used.

  The four discretizing families and `identity` closed the rest, taking it to **466 of 466** — and
  the reason this class had given for skipping them, that their boundaries were "recorded in a
  different shape", turned out to be a guess and wrong: each records a plain numeric domain and a
  range, the same two facts every other branch compares. What differs is only which property holds
  the domain — a quantile scale's is its sample of the data, a threshold scale's its cuts.

  **With every kind named, the `when` is exhaustive and the `else` is gone.** The guarantee is the
  compiler's now rather than a test's: a scale family added to the sealed hierarchy without a branch
  is a build error, not a silence. `ScaleComparisonCoverageTest` was written to watch the gap and
  now asserts the total instead, because policing a list of exemptions is worth less than a type
  that admits none.

  All 152 scales that had never been compared agree with upstream, once the four differences above
  were fixed.

- **The Vega-Lite surface was half a unit to a unit small on every chart, and the stated reason was
  wrong.** The row explained it as a guide extent the mark comparison could not see, "because text
  bounds are excluded by design". It was not that.

  Every shortfall was exactly 0.5 or 1.0 and never anything between, across all 193 affected
  fixtures — the signature of a half-pixel rather than of accumulated measurement. `strokedFrame`
  unioned the frame's own stroked rectangle into the measured reach, where upstream takes the union
  of the frame's extent and its children's and expands **that** by half the stroke. So
  `min(-46, -0.5)` left an edge at -46 where upstream has -46.5, and since every Vega-Lite chart
  carries a `cell` style with a one-unit border, every one of them was short.

  Checked edge by edge against upstream on a minimal chart before changing anything: -46 to -46.5,
  306.74 to 307.24, -6.74 to -7.24, 332 to 332.5 — all four exact under the union-then-expand model
  and none of them under the old one.

  The worst difference across all 566 dimensions of the corpus is now **0.0002**, which is the
  arc-approximation allowance rather than anything about the frame. `SurfaceSizeShortfallTest` is
  renamed to `SurfaceSizeTest` and now holds the equality in **both** directions, because the
  failure it guards against has changed: an over-expansion making every surface a unit too large
  would have satisfied "at most a unit small" just as well.

- **The foreign-coverage list is computed from the API that is actually there, not from the recorded
  snapshot.** The other half of the ordering fix above, and the half that bites in *check* mode:
  asking "which public members have no foreign counterpart" against last commit's boundary reports
  every newly exported member as a hole.

  Not hypothetical — adding a `push` property to `SignalSpec` reported `SignalSpec.getPush` as
  unreachable while the header exported it perfectly well, and the real signal, the API diff, is
  printed second and so never reached. It cost a detour into why a property was not being exported
  when it was.

  `foreign-coverage.py` now takes the API list to read as an argument, and `foreign-api.sh` passes
  the header it just extracted. In accept mode the snapshot has already been rewritten from that
  header, so the two agree; in check mode they did not.

  `--selftest` grew a second case for it: taking a genuinely exported member *out* of the snapshot is
  the same input as one that has just been added on the Kotlin side, and the check has to answer with
  the API diff rather than with a coverage list full of members that cross perfectly well. Verified
  by putting the old behaviour back, where it fails.

- **`invert('name', [lo, hi])` answered null for every scale.** The range form — the one every brush
  in Vega's gallery is written with — reached `asDouble()`, came back NaN, and the whole call
  produced nothing. Null reads as zero to the arithmetic downstream, so a brushed detail panel got
  the domain `[0, 0]` rather than staying where it was.

  The band and point scales already had `invertRange`, matched to upstream and tested through
  `invert(position)`. Nothing had ever called it with two ends.

  Every case is upstream's own answer, read from 6.3.1 rather than derived, including the ones that
  look like mistakes and are not: a range written high-to-low gives the same answer as low-to-high,
  because upstream orders the **range inputs** rather than the results — so on a scale whose range
  runs backwards the answer descends, `[9, 4]`. A one-element array answers a pair with a hole in it
  rather than refusing, and a range reaching outside the scale extrapolates rather than clamping.
  A band whose range runs backwards answers the values at the other end, `["b", "c"]`.

- **No scale function worked inside a signal handler, and nothing said so.** `invert`, `scale`,
  `domain`, `range`, `bandwidth`, `bandspace`, the whole geo family, `treePath` and `treeAncestors`
  all answered null in a handler's `update` — and null is zero to arithmetic.
  `{"events": "click", "update": "invert('x', x())"}` is how every pan and zoom in Vega's gallery is
  written, so this is not an edge: it affected top-level handlers as much as any other.

  `SignalUpdater.HandlerScope` and `EventDispatcher.EventScope` each wrap the chart's scope to add
  one thing — the values an earlier handler in the batch has set, and `event` — and each implemented
  `ExpressionScope` by hand, naming `datum`, `signal`, `dataset` and the item hooks. Everything they
  did not name took the interface's default, which is `VegaValue.Null`. Both now delegate with `by`,
  which is what `DataResolver`'s own wrapper already did.

  The filter case is the worse half and has its own test: a filter that cannot be evaluated
  *suppresses* the event, so there is no wrong value to notice — the chart simply stops responding.

  `indata` survived, and that is the point rather than a footnote: its default is written in terms of
  `dataset()`, which these wrappers happened to override. Which members broke was decided by which
  ones each wrapper's author thought to name, and nothing recorded that choice — a defaulted member
  added to the interface tomorrow would have been null here again. A hand-written wrapper around an
  interface with defaulted members is a silent hole by construction.

- **`foreign-api.sh --accept` needed running twice, and left the Apple gate red in between.** The
  coverage list is computed *from* the API snapshot — `foreign-coverage.py` answers "which public
  Kotlin members have no foreign counterpart" by reading `foreign-api.txt`, the recorded file rather
  than the header just extracted — and the two were written in the other order. So accepting asked
  the question against the *previous* commit's boundary: a member that had just started crossing was
  recorded as one that does not, the next check recomputed against the now-updated snapshot, found
  it crossing, and reported a difference nobody had introduced.

  Both members added to the boundary this week hit it, and the second time it was misread as a stale
  framework rather than as an ordering — which is the more expensive failure, because the remedy for
  a stale artefact is to relink and the remedy for this is to accept again, and neither explains the
  other. The snapshot is now written first.

  `scripts/foreign-api.sh --selftest` holds the property, and the Apple gate runs it beside the
  check it guards. It reproduces the bug without touching any Kotlin: telling the snapshot that a
  member crosses which does not is the same input as one that genuinely just started crossing, and
  the check after the accept has to come back clean. Verified by putting the old ordering back,
  where it fails.

- **A projection type this engine does not build is now reported instead of quietly not applying.**
  Found by the coverage probe above, on its first run, and silent in the worst available way: all
  ten sites that build a projection fall back to the identity stream when the type is unknown, so a
  misspelt `"type"` drew the geometry in raw degrees — a couple of hundred units across, in the
  corner, at a plausible enough size to read as a projection that looks wrong rather than one that
  was never applied.

  `VEGA_PROJECTION_UNSUPPORTED_TYPE` is warned once, at the compiler, which is the only place that
  still knows the projection's name; the chart still draws, since the rest of it is unaffected.
  Distinct from the existing code for a projection *named but never declared*: that one says the
  reference dangles, this one says the block is there and its type is not a word this engine knows.

- **A signal handler declared inside a group mark never fires, and now says so.**
  `VegaChartController.publish` builds its event bindings from the specification's *top-level*
  signals, so a signal declared inside a group carries its `on` handlers into a compile nothing
  dispatches to. The handler was unreachable in silence, which is what ADR 0011 exists to forbid.

  Found by settling two audit questions that turned out to be one fixture. Vega's own
  `overview-plus-detail` declares `brush`, `anchor`, `xdown`, `delta` and `detailDomain` inside its
  `overview` group, so **brushing the overview does not move the detail panel at all**. The audit had
  recorded that first as a scale bug (C4, `buildTime` ignoring `domainRaw`) and then as a
  `push: "outer"` question (Q6). Both were real; neither was the reason it does not work.

  Reported rather than fixed here, because the value is the harder half: signal overrides are keyed
  by name in one flat map, so a group signal's value has nowhere to live across the
  whole-specification recompile a fired handler triggers. The diagnostic names the count and the
  workaround; dispatching into group scopes is its own piece of work.

- **Two rows quoted divergence counts that were years out of date**, claiming "the last five are
  pinned" and "thirteen signatures pinned" against a file holding four. The entries had been deleted
  as the bugs were fixed, which is the mechanism working; the prose beside it was not derived from
  anything. `DocumentedNumbersTest` now checks the count against the file, so a row cannot quote a
  stale one — a claim about a file *in this repository*, checkable in a second, and unchecked for
  months.

- Two tests that borrowed `wordcloud` as their example of an unimplemented transform now use an
  invented name. With every documented transform implemented, a test about "a transform this engine
  does not have" can no longer borrow a real one; what it guards is a misspelling, or something
  upstream adds after the pinned version.

- **Upstream property coverage is measured, not written down.** `UpstreamPropertyCoverageTest` asks
  the parser about every property upstream's own schema documents — one property at a time, five
  candidate values each — and `docs/upstream-coverage.md` is generated from the answer. The result:
  **247 of 247** consumed across axis (79), legend (72), `encodeEntry` (69), projection (14) and
  mark (13).

  It exists because the prose was wrong by fifty in the flattering direction's opposite:
  `SUPPORTED_FEATURES.md` said the axis had "forty-odd properties this engine does not honour" when
  the number is zero. Five more rows said `timeParse`, the date functions, `scale`/`invert`/
  `gradient`, the colour constructors and the scale domain overrides were "not implemented" while
  every one of them works — each citing a reason that had stopped being true, "needs time scales
  first" and "a scale registry the evaluator cannot reach yet". Those six rows are corrected.

  What the measurement claims is narrow and stated in the file: whether a property *name* is
  recognised for some plausible value. Whether it is honoured *correctly* is the differential
  corpus's question, and that already answers it by comparing whole scenes.

  Two ways this nearly reported fiction, both caught before landing. Reading the `*_CONSUMED` sets
  gave "30 axis properties missing", because `AXIS_CONSUMED` is `setOf(…) + guideStyleKeys(…)` and a
  reader who stops at the first bracket undercounts by sixty. Then probing with one value per
  property gave "19 missing", because consumption is type-sensitive and `"labelColor": 1` is not
  recognised where `"labelColor": "red"` is. A test that asserts an invented property *is* counted
  is what keeps the numbers from being vacuous — and it earned that place immediately, by catching
  that the mark probe emitted `"marks"` twice and measured everything against an empty array.

- **A release verifies on macOS as well as Linux.** `release.yml`'s `verify` job ran on Linux only,
  where `check.sh` skips both Apple gates — `swift` needs a Mac and `ios-ui` needs a simulator — and
  the `publish` job that builds the XCFramework and writes `Package.swift` runs no suite of its own.
  So a release shipped the Swift package having run none of its 158 tests and none of the three UI
  tests that are the only end-to-end check of VoiceOver. 0.5.0 went out that way. `verify` is a
  two-host matrix now, the same shape `ci.yml` uses; the oracles and the release preconditions stay
  on the Linux leg, being questions asked once per release rather than once per host.

  The same hole as the instrumented suites, which `verify` also skipped for want of a device and
  which now have their own job.

- **The iOS demo's UI tests run in the gate.** Three tests, and the only place VoiceOver is checked
  end to end: every bar is its own labelled element, the axes are described, and activating an
  element selects the mark it stands for. `check.sh` gains an `ios-ui` gate, skipped with a reason
  on a Mac with no simulator runtime, and `ios-demo.sh --test` now writes JUnit XML — because
  `xcodebuild` emits only an `.xcresult`, and a gate whose result reaches nothing would have left
  the row citing it generating as unproven for ever.

- **`ktecma262` 0.3.0, and six things this repository was writing out itself are now its.** The
  library answered five capability requests (ktecma262#5 to #9) that came out of the
  regular-expression literal work, and adopting them removes about 190 lines of hand-transcribed
  ECMA-262:

  - **Whitespace and line terminators.** `isEcmaWhiteSpace` was `internal` and there was no
    *LineTerminator* predicate, so both tables were written out here — nine code points and a
    category check. Both are public now.
  - **Regular-expression literals.** `scanRegExpLiteral` finds a literal's delimiters, which is the
    escape and character-class tracking the library's own pattern parser already does. Forty-five
    lines to eight.
  - **String escapes.** `decodeEscapeSequence` owns `\xHH`, `\u{…}`, *LineContinuation* and the
    `\0`-only-if-no-digit rule. Sixty-seven lines to eight, with a new test pinning the awkward
    cases so the swap is shown to change nothing a specification can see.
  - **`new Date(...)`.** `makeFullYear`, `makeDay`, `makeTime`, `makeDate` and `timeClip` replace the
    transcription of the same. What stays is `LocalTZA` — turning a *local* time value into an
    instant needs a time-zone database, which the library rightly does not carry.
  - **`ToInt32`/`ToUint32`.** The modulo-2^32 wrap is the library's; the coercion in front of it is
    this value model's.

- **A numeric literal is read by ECMA-262's rules rather than the platform's.** `parseNumber` used
  Kotlin's `toDoubleOrNull` and `toLongOrNull(16)`, which disagree with JavaScript in both
  directions: the hex path overflowed to null past 64 bits, so `0xFFFFFFFFFFFFFFFFFF` — an ordinary
  double in a browser, at 4.72e21 — was a **syntax error**, and hex literals are exactly what colour
  arithmetic is written with. Octal did not lex at all. Kotlin also accepts `1d`, `1f` and `0x1p3`,
  none of which is a JavaScript number. (#155)

- **`DateValues.parseIso` deliberately stays.** `parseDateTimeString` was added for it and was
  measured against it before deciding: where both parse they agree exactly, but the strict grammar
  answers `NaN` for four shapes a real engine accepts and this repository's own vectors contain —
  an offset written `-0500` without its colon, a space instead of `T`, and two or nine fractional
  digits instead of three. `Date.parse` is allowed an implementation-defined fallback and every
  browser has one. Swapping would turn four accepted inputs into a datum silently leaving the domain.


- **A new fixture's container announcements were compared against nothing.** `MarkContainerTest`
  walks the harvested reference and asks this engine for a matching answer, so a fixture the
  reference has never heard of is not compared — and not reported either, since there is nothing to
  disagree with. Two fixtures landed that way, because their references were built by running
  `oracle-js/src/reference.js` directly, which writes the scene comparison and nothing else, where
  `scripts/oracle.sh` also harvests the captions and the containers. The existing floor could not
  see it: it counts rows rather than fixtures, and 2,234 is comfortably over 300 either way.

  The harvest is now complete, and a second test requires every fixture in the corpus to appear in
  it. `guide-captions.json` deliberately gets no such check — a fixture with no axis, legend or
  title genuinely has no caption, and 55 of them do not.

- **A stroked `path` mark under `scaleX`/`scaleY` measured twice too wide.** The stroke allowance —
  half the width, or `miterLimit/2` widths where a miter join can run past a vertex — was added to
  the path's bounds in the mark's **own** coordinates, and the node's transform then multiplied it.
  With `scaleX: 8` and a two-unit stroke that is a 32-unit margin where upstream has 4: a path
  measured 108 units wide where upstream says 52.

  Upstream renders the path *through* the transform and expands afterwards, so the allowance is in
  screen space — `scaleX` stretches the shape, not the pen. The expansion is now divided by the
  node's own scale so that the transform puts it back, which is exact for scaling without skew and
  leaves every unscaled path where it was.

  **Nothing in the corpus covered it.** Of 195 fixtures, not one both scaled and stroked a path, so
  `path-scaled-stroke` was written to catch it — five outlines across three marks, covering the
  miter allowance, a square cap and a round join, a non-uniform scale, and a miter limit below the
  default so that "divided by the scale" is separated from "divided by whatever happens to be 4".

- **A mitre limit was never actually compared against upstream.** The differential harness recorded
  `strokeMiterLimit` as a *string*, beside the cap and the join; upstream's `normalize.js` records
  it through `styleValue`, which leaves a number a number. `compareMark` looks a channel up on the
  side upstream put it, so every mitre limit read as "absent" here and the difference was announced
  for a channel no fixture had ever set. The first fixture to set one reported five marks at once.
  It now goes on the numeric side, for paths, symbols, rects, groups and rules alike.

- **Every mark's VoiceOver touch target was stacked on the first one.** The Apple accessibility
  overlay positioned its elements with SwiftUI's `.offset`, which is a *render* transform: it moves
  what is drawn and leaves the view where layout put it, and an accessibility frame comes from
  layout. So all forty-eight elements of a bar chart reported the same origin with only their size
  varying, and touch exploration — most of what makes a chart explorable to a reader using VoiceOver
  — landed every tap on the y-axis. `.position` places the centre and is layout, so what a reader
  touches is now what is drawn.

  It survived because the two tests that could see it ran nowhere. The row in
  `SUPPORTED_FEATURES.md` claiming a SwiftUI chart view cited `AccessibilityUITests` as evidence and
  the generated status column said so — "unproven here" — and behind that the Xcode project had two
  duplicated object ids and `xcodebuild` refused to open it at all: *The project is damaged and
  cannot be opened*. Two objects each claimed one id, a file reference sharing with a build phase,
  so Xcode resolved one and called a group method on the other.

- **A time axis keeps the day width the host's locale states.** `VegaLocale.timeTickFormats` read
  the field *order* off the locale's `date` pattern and then wrote the day back as a hard-coded
  `%d`, discarding the width the same pattern gave it. A host supplying `%-d %b %Y` had `%-d`
  honoured by `timeUnitSpecifiers` and ignored here, from one locale value: `3 mei` asked for and
  `03 mei` drawn. A month-first locale was affected too, by falling through to d3's padded default
  rather than by deriving anything.

  Only the day comes from the pattern, and deliberately not through `withFields`: a week's tick
  wants the month *name*, so `%d-%m-%Y` has to yield `%d %b` and not `%d-%m` — that would be a
  different label rather than a wider one. A month-first locale writing a padded day still derives
  nothing, which is what keeps d3's default a default. (#151, the same discard as #97 one path over.)

### Performance

- **Resolving a font on Apple is about seven times cheaper, and a host's face is now cached at all.**
  Two things, found by measuring rather than by reading.

  The reported one: `CoreTextFonts` returned the host resolver's answer *before* the cache was
  consulted, so a host that supplied a resolver — which is what the documentation asks a host to do
  — rebuilt a `CTFontCreateCopyWithAttributes` copy for every advance, ascent, descent and line
  height, on every measured line, and again on every drawn run. The reason it was uncached was the
  key: a family name does not say which resolver answered, and the cache is process-wide, so two
  charts with different resolvers would have shared an entry. Keying on the *face the resolver
  returned* — `CFEqual`, so identity rather than a hash gamble — removes the hazard instead of
  avoiding it. (#152)

  The larger one, which the issue did not predict and the numbers did:
  `FontStack.shared.families(stack:)` was **86 per cent** of the cost of resolving a font, at 2.77µs
  of a 3.23µs call. It is a Kotlin object reached across the Obj-C bridge and it was called on every
  lookup, so a chart paid a bridge crossing and a list conversion per metric for what is a comma
  split. It is memoised per family string now — safe because it is pure, and memoised rather than
  reimplemented in Swift so that every renderer keeps splitting a family list by the same rule
  (#123). A 60-style working set went from 3.23µs to 0.48µs a call.

  The cache's own LRU bookkeeping was also linear *per hit* — `order.removeAll { $0 == key }`, an
  `==` per resident key, and for a face key that is a `CFEqual`. It stamps a counter now, so a hit is
  a dictionary read and an integer write and the only scan is on eviction.

  Worth recording against the issue's open question: `CTFontCreateCopyWithAttributes` costs about
  0.95µs, so CoreText does memoise it internally. The font copy was real but it was never the
  expensive part.

## 0.5.0

### Changed

- **`VegaLiteCompilation.vega` states its null contract.** An ERROR-severity diagnostic does **not**
  imply `vega == null`: a document can compile to a usable chart and still report that one construct
  in it was not honoured. Null means no specification was produced at all. A host should check for
  null *and* read the diagnostics.

- **`vega-loader` is named in the README.** It is published and ABI-dumped, and was absent from both
  the module list and the pipeline diagram — a module a consumer can depend on and could not find.

- **`SceneExporter.toPng` no longer takes a `quality`.** PNG is lossless and Android documents the
  argument as ignored for it, so a caller passing 80 to get a smaller file got the same bytes and no
  way to find out why. A smaller file is `BitmapExportOptions.pixelScale`.

- **`scripts/test-core.sh` runs every core module.** It named six by hand and predated two of them,
  so `vega-lite` and `vega-loader` — about eight hundred tests, the whole Vega-Lite compiler among
  them — were absent from what the README sells as the JVM suite. A broken Vega-Lite compiler passed
  it cleanly. The list is derived from `settings.gradle.kts` now, so the next module added is in it.

- **`ChartSession.set(signal:to:)` is queued like every other mutation.** It was the one entry point
  that was not, and it is the one a reader can reach *while* a chart is loading — a slider on a
  specification still compiling remotely. `setSignal` walks the signal updater and the event
  dispatcher that `setSpecAsync` is at that moment rebuilding off the main actor, which is the exact
  race the queue exists to prevent. The value is still recorded immediately, so a choice made during
  a load survives into the chart that load produces.

- **Three process-lifetime caches on the Apple side are bounded.** Decoded images, `CTFont`s and
  dataset text all grew without limit for the life of the process, and two of them are keyed on
  something that varies per chart — a font's *size*, a dataset's URL. Images and dataset text are
  bounded in bytes rather than in entries, because a `heatmap` raster is megabytes where an icon is
  kilobytes and Vega's own `flights-200k.json` is twelve megabytes; fonts are bounded by count. All
  three evict least-recently-used, so a chart being redrawn keeps its working set.

- **`SceneDrawTarget` and `DrawTarget` carry the item's blend mode.** Both the Compose Multiplatform
  renderer and the Apple one ignored the `blend` channel outright — no drawing, no diagnostic, no
  row in the feature table — while the Android View mapped all sixteen and exported SVG carried all
  sixteen. One specification therefore produced two different pictures depending on the host, and
  only one of the two admitted to a gap. Both now map every mode, through `BlendMode` on Compose and
  `CGBlendMode` on Apple. A custom target has one more parameter on each of its five draw methods;
  on Kotlin it defaults to `SceneBlendMode.NORMAL`.

- **`rememberVegaChartController` takes the device's own text metrics.** It built a controller with
  the deterministic default engine — fixed ratios, font scale 1, no host faces — while the view
  underneath drew with `AndroidTextEngine` at the reader's own font scale. At the largest
  accessibility text size that lays every label out about a third narrower than it is painted. It
  now builds an `AndroidTextEngine` from the composition's configuration, and takes the same
  `fontResolver` the chart does.

- **`SceneExporter` centres, caps and says what it needs.** The export drew at the top-left of the
  page while every renderer centres; a `pixelScale` of 30 asked for a nine-gigabyte bitmap with
  nothing to stop it; and the default renderer has neither the host's faces nor its image resolver,
  so an export taken the obvious way was not the chart on screen. `VegaChartView.exporter()` hands
  over one built from the view's own seams.

- **A Vega-Lite specification with no `data` compiles, and reads a table called `source`.** It used
  to be an ERROR *and* a non-null result whose marks read a dataset called `""` — so a host
  following the README's stop-on-null pattern handed the runtime something broken. Upstream compiles
  it to `"data": [{"name": "source"}]`, which is exactly the seam a host supplies its own rows
  through: set `VegaChartController.hostData` to `mapOf("source" to rows)`.

- **An encoding channel that is not a channel is dropped, with a diagnostic.** Upstream warns and
  drops; this engine kept it, so a typo like `colour` entered the aggregate's `groupby`, the spoken
  description and the tooltip's field list, and produced a chart grouped by a column nothing was
  coloured with. Unchanged for `geojson`, `xError` and `yError`, which have their own message.

- **`Fields.varName` is ASCII, like the `\W → _` it transcribes.** Kotlin's `isLetterOrDigit` is
  Unicode, so a column called `año` kept its `ñ` here and lost it upstream — two different signal
  names for one specification.

- **A number written into an emitted expression is `String(n)`.** Two hand-rolled spellings — one in
  `Fields`, one in `LayoutSize` — wrote `1.0E-7` where JavaScript writes `1e-7`, and the second
  saturated `toLong()` at 9.2e18 while allowing values up to 1e21 through. Both delegate to
  `Decimals.jsString` now.

- **A mark carries a tooltip only when its specification asked for one.** `MarkEncoder` fell back
  to the whole bound row when no `tooltip` channel was written, on the stated grounds that upstream
  does the same. It does not: a probe against vega 6.3.1 answers `undefined`, and `tooltip` is not
  even a property on the item. So every mark on every chart carried a tooltip holding whatever its
  dataset held — and a chart is routinely drawn from a table with more columns in it than the chart
  shows, which makes that a disclosure on hover from a specification that asked for no tooltip.
  `NodeMetadata.tooltip` is now null unless the channel produced a non-nullish value; a host that
  wants the row reads `NodeMetadata.datum`, which is also what `MarkHovered` and `MarkClicked`
  carry. The facet-cell path in `AxisBuilder` and `LegendBuilder` already worked this way.

- **`HttpTransport.get` takes the byte budget.** A cap applied after the read is not a cap: the
  whole response is in memory by the time it is checked, which is the thing being defended against.
  The loader hands its `maxResponseBytes` down so a transport can stop reading, and the JVM one now
  does — a bounded streaming read, decoded with the charset the response declared. A custom
  transport has one more parameter; ignoring it leaves the old behaviour, since the loader still
  checks the body it gets back.

- **A font resolver is asked for one name, on every host.** `ComposeTextEngine` called a host's
  `fontFamilyResolver` once with the whole CSS stack — `"Noto Sans, Chart Sans"` — and let
  `namedFontFamily` split it, while the Android and Apple engines called theirs once per entry.
  The same host closure therefore had to be written differently per renderer, which is the #123
  defect one level up: not which names an engine reads, but what it asks a host. The engine now
  walks the stack and offers each entry in turn, and falls back to a generic itself.

  For a host passing `namedFontFamily(myFonts)` nothing changes. A host with its own closure that
  matched on the *unsplit* string has to match on a name instead — which is what it already had to
  do to work on the other two renderers.

  `namedFontFamily` correspondingly does one thing now: look a single name up in the map, quotes
  and spaces trimmed. Splitting the stack and falling back to `genericFontFamily` were the
  engine's job and are done there, so calling it directly with a stack or a generic returns `null`
  where it used to answer.

- **`SvgOptions.idPrefix` says what it is for.** Ids are sequential from document order, so two
  documents rendered with the same prefix generate the same ids and an `xlink:href="#vc0"` in the
  second resolves against the first when both are inlined into one page. No behaviour changed; the
  documentation did.

- **`AxisDefaults.TITLE_MIN_EXTENT`/`TITLE_MAX_EXTENT` are `MIN_EXTENT`/`MAX_EXTENT`.** They clamp
  the **axis** extent — the reach of its ticks and labels — which is what upstream calls `minExtent`
  and `maxExtent`; the old names read as a property of the title and are not one.

- **`groupTuples` and `groupKey` answer a `GroupKey` rather than a list of raw values.** What makes
  two rows one group is upstream's own string coercion — its `fastmap` is object-backed, so the
  number `1001` and the string `"1001"` are one property and therefore one group — and keying on
  the raw values split what upstream merges. `GroupKey.values` carries the first row's spelling,
  which is where upstream reads a group's own fields from too, so a caller reading them positionally
  changes one line.

  `BinTransform.binSettings` gained a `steps` parameter, in the position upstream reads it.

### Added

- **Four expression functions upstream has and this engine did not:** `isNaN`, `atob`, `btoa` and
  `encodeURIComponent`. They live in `vega-expression`'s **codegen whitelist** rather than in its
  `functionContext`, and the test asserting that `knownUnsupported` is empty read only the second
  table — so the guarantee was auditing the wrong list and all four were missing behind it. The
  test now reads both. `isNaN` is `Number.isNaN`, so it does not coerce: `isNaN('x')` is false.

- **`VegaValue.Undefined`, because JavaScript has two absent values and this model had one.**
  Reading a property that is not there now yields it, and nothing else produces one. `isNullish`
  is the `_ == null` screen that covers both, which is the idiom upstream writes every one of its
  own missing-value tests with.

  Two host-facing readers gained an answer: `ForeignValue.kind` and `ForeignSignals.kind` return
  `"undefined"` where they used to return `"null"` for a value an expression produced from a
  missing field. A host that does not care can test both.

- **`bin` reads `steps`**, upstream's third branch for choosing a step size: `span / maxbins`, then
  the largest listed step still below it. Neither read nor reported before, so a chart asking to be
  binned only on the round numbers it has axis labels for got whatever the automatic rule chose.

- **`pie` reads `sort`**, which decides which row gets which sweep and leaves the rows where they
  were. It is a boolean in upstream's own `Definition`, and a chart asking for its biggest slice
  first got its slices in data order with no diagnostic.

- **Eight diagnostic codes**, so a host can tell apart conditions that used to share one:
  `VEGA_DATA_LOAD_FAILED` (the only one that describes something outside the specification, and the
  only one a retry is meaningful for), `VEGA_DATA_UNREADABLE`, `VEGA_SCALE_NOT_BUILT`,
  `VEGA_ENCODE_INVALID_VALUE`, `VEGA_DUPLICATE_DEFINITION`, `VEGA_INTERACTION_UNSUPPORTED`,
  `VEGA_COMPILE_LIMIT_EXCEEDED` and `VEGA_COMPILE_FAILED`. Nothing was renamed or removed; the
  conditions that used to report `VEGA_PARSE_UNKNOWN_PROPERTY`, `VEGA_SCALE_UNSUPPORTED_TYPE` or
  `VEGA_EXPORT_IMAGE_UNRESOLVED` from the *runtime* now report one of these instead.

- **`PathData.containsNonZero`**, the containment test that agrees with what a fill paints, and
  **`isSafeHref`**, upstream's `href` allowlist as a predicate a host can apply to the link a
  `MarkClicked` carries before following it.

### Fixed

- **A deeply nested document is refused before the JSON parser descends into it.** The parser
  recurses once per `{`, so a document a few thousand levels deep exhausted the thread's stack —
  and *how many* thousand depends on the stack the host gave that thread, which is not something an
  engine can rely on: the same document parsed on a macOS laptop and took the process down on a
  Linux CI runner, in the same commit. `VegaJson.MAX_JSON_DEPTH` is checked by a scan that does not
  itself recurse, so it works on Kotlin/Native too, where a `StackOverflowError` cannot be caught at
  all.

  It is **192**, and the number was measured against the tightest target rather than the roomiest: a
  document that parses is one the compiler then walks, and through `ChartSession` on macOS that walk
  dies at about 450 where the JVM survives 511, so the parse bound has to leave room for everything
  downstream of it. 192 is sixteen times the deepest document in this repository's corpus, and still
  high enough that a document can reach `MAX_GROUP_DEPTH` and `MAX_VIEW_DEPTH` — a limit the parser
  refuses first is a limit nothing can ever report.

  This closed the last hole in "nothing throws": `SpecCompiler.compileJson`, `VegaLiteCompiler
  .compileJson` and `VegaLiteInput.toVega` all guard the *compile*, and all three parse first.

- **A `sequence` transform cannot ask for more rows than the heap holds.** Its count came straight
  from three numbers a document wrote, so `{"type": "sequence", "stop": 1e9}` was an
  `OutOfMemoryError` about four seconds later — an `Error`, so not something `SpecCompiler`'s guard
  catches, and not something Kotlin/Native could catch at all. The same shape as the stack overflows,
  one resource over. Bounded at `MAX_SEQUENCE`, which is the number its own **expression** twin has
  used since it was written; the asymmetry was the defect rather than the number.

  `density`, `cross`, `kde2d` and `isocontour` were probed for the same shape and already clamp.
  Catastrophic regex backtracking was probed too: ktecma262 has a step limit, so a
  specification-supplied `(a+)+$` is refused rather than hanging.

- **`linuxX64Test` runs in the gate.** `linuxX64` was compiled and never executed, so its
  `commonTest` suites — the decimal expansion, a specification's own regular expressions, the two LRU
  caches, and now `DeepInputTest` — had run on no machine at all for a shipped target. Named only in
  the Linux branch, because Kotlin registers the task everywhere and disables it off Linux, and a
  disabled task is the silent skip the Apple block beside it already exists to prevent.

- **The Apple surface has a generative gate too.** `DeepInputTests` drives the same pathological
  shapes through `ChartSession` — the way an app reaches them, across the Obj-C boundary, on text a
  reader pasted. Two things can break there that cannot break in the Kotlin suites: the bridge could
  lose a diagnostic, and `ChartSession` parses `hostConfigJson` itself on a path no Kotlin test
  takes.

  It found the `MAX_JSON_DEPTH` miscalibration on its first run, because it compiles what it parses
  and the Kotlin suite did not: that suite's "nested JSON" shape called `parseOrNull` and stopped,
  so it proved the parser survived and said nothing about the pipeline behind it. Both shapes now
  compile.

- **A date test no longer depends on which edition of the time-zone database the host ships.**
  `JsDateTest` pinned absolute timestamps for the years 0 and 100 in a *local* zone. What an
  implementation answers for an instant earlier than a zone's first recorded transition is not
  something the database settles, and the offset itself moves between editions — Amsterdam became a
  link to Brussels in tzdata 2022b, which changed its local mean time from +00:19:32 to +00:17:30.
  So the suite passed on macOS and failed on Linux the first time it ran on both. Those two years
  are stated in UTC now; the rule under test is how a *year* is read, which has nothing to do with
  the offset.

- **The native test binaries have a zone at all now, and it is deliberately not the JVM's.**
  `tasks.withType<Test>()` is Gradle's *JVM* test task and a `KotlinNativeTest` is a sibling of it
  rather than a subtype, so the zone, the heap and the stack were pinned for `jvmTest` and for
  nothing else — `linuxX64Test` and `macosArm64Test` ran in whatever zone the machine was in.

  They are pinned to **UTC**, not to `TEST_TIME_ZONE`. Everything that depends on the zone — the
  references, the oracle comparisons, the Node process — runs on the JVM, and no native test
  consumes a zone-dependent golden. What a native run is *for* is a `commonTest` suite that reads
  the ambient zone without meaning to, and the only thing that catches one is running it somewhere
  the JVM is not; pinning both sides to Amsterdam would throw that away to buy nothing. So a suite
  that picks up the ambient zone now fails on the machine of whoever writes it rather than on
  `main` after the merge.

  `PinnedTestZoneTest` asserts the JVM pin arrived, because a build script can state a pin but
  cannot observe what the test process got. It checks the zone by its **rules** rather than its
  name: `Europe/Amsterdam` is a link to `Europe/Brussels`, so an id comparison can fail on a host
  where the pin worked. Kotlin/Native on Linux turns out not to honour `TZ` at all — it reports
  `Etc/UTC` under a pin of `Europe/Amsterdam`, which is how all of this was found.

- **Eight suites moved from `jvmTest` to `commonTest`.** An audit of the 132 JVM suites found 76 that
  use no JVM-only API; moving all of them would be wrong, because a native run is slow and most
  assert chart semantics that cannot vary by target. The eight that moved are the ones where the
  platforms genuinely differ — the limit suites, where an overflow is catchable on the JVM and a
  `SIGSEGV` on Native, and the number, date and identifier-grammar suites, which sit on each
  platform's own maths, calendar and regex engine. The rule is written down in `build.gradle.kts` so
  the split stays a decision rather than a leftover.

- **The deep-input gate runs on every target, not just the JVM.** It matters most where it was not
  running: on Kotlin/Native a stack overflow is a `SIGSEGV` that kills the process — exit 139, no
  catch, no teardown — where the JVM raises a catchable `StackOverflowError`. So the target with the
  smallest thread stacks and the hardest failure was the one the test could not see. `DeepInputTest`
  moved to `commonTest` and now executes on all five.

  Every bound this needed was already in `commonMain`, which is why moving the test found nothing
  new — bounding rather than catching was the only thing that could have worked there.

- **A deeply nested event selector no longer takes the compiler down.** `EventSelector`'s `one` and
  `between` are **mutually** recursive over bracket nesting in a selector string, so a pasted
  Vega-Lite document with a few thousand `[` in a `select.on` threw `StackOverflowError` out of
  `VegaLiteCompiler.compileJson` and `VegaLiteInput.toVega`. A selector nested past sixteen levels is
  now taken as a literal string, which is what this parser already does with every selector it cannot
  read.

  Found by building a call graph over the compiled classes and looking for cycles — mutual recursion
  is invisible to anything that searches for a function calling itself.

- **The test JVM's stack is pinned, like its heap and its time zone.** A thread's default stack size
  is the platform's, not the project's, so the local gate reported green for a defect CI caught.
  Pinning it to 1 MB — HotSpot's own default on 64-bit Linux — makes the gate mean the same thing on
  a laptop and on CI, which is what `maxHeapSize` and `TZ` beside it already do. It found a second
  instance of the same class of bug on its first run.


- **A mark's items are in data order in the scene, as upstream's are.** `zindex` was applied when the
  scene was *built*, and upstream applies it when it draws — which this engine also does, in
  `paintOrder`, in every renderer and in the hit index. Sorting twice was not a wrong picture, but it
  made the scene tree a different tree from upstream's: `children` read positionally gave a different
  row than `items` does, and **no differential fixture could carry an item `zindex` at all**, because
  the record is compared position by position. The new `item-zindex` fixture is what found it.

- **A controller shared between two views says so.** `contentScale` is per-view, so two views of
  different sizes each overwrite the other's fit and one of them hit-tests by the ratio between them.
  Documented on the property, and a second conflicting fit now reports
  `VEGA_INTERACTION_UNSUPPORTED`.

- **`invert` is the inverse of `apply` on a multi-stop pow or log scale.** `apply` has been piecewise
  since a three-stop power scale was found interpolating across both segments; `invert` still read
  only the first and last stop, so the two were not each other's inverse and the gap grew with how
  unevenly the stops were spread. `invert('s', x())` is how a specification turns a pointer into a
  data value, so a brush on such an axis selected a range with the wrong numbers in it.

- **`lookup` matches a null key.** Upstream's index is object-backed, so a null key is stored under
  `String(null)` and a row whose key is null finds it — probed. Skipping them meant a table that
  deliberately provides a row for "no value", which is the ordinary way to label a missing category,
  gave every such row the default instead.

- **A tick label past 2^63 is the number.** `Double.toLong()` saturates rather than overflowing, so
  every value above about 9.2e18 printed the identical `9223372036854775807`.

- **A time tick is labelled by interval floors, not local field values.** d3 asks `hour(date) <
  date`; this asked `at.hour != 0`, which is the same question only in zones whose day begins at
  midnight. Santiago, Havana and Tehran move the clock forward at 00:00, so the first instant of
  that day is 01:00 — and there, once a year, a day tick was labelled as an hour.

- **`Ticks.nice` answers the domain it was given when it cannot converge**, rather than a
  half-niced one that is neither what was asked for nor a rounded number. Its cap is a safety net —
  d3 has none, because the step converges — and it was low enough to be reachable.

- **A log scale's non-integer base keeps its fractional tick count.** d3 passes `j - i`, the
  difference of two *logarithms*, straight to `ticks`, which divides by it; this truncated it to an
  integer and raised anything below one back up to one.

- **The differential comparison can see a `defined` gap.** Both sides flattened a `moveTo` and a
  `lineTo` into a bare point, and `normalize.js` never read the `defined` channel at all — so a line
  broken into subpaths and a line drawn straight through the break produced the *identical* record.
  A regression joining across a gap passed every assertion on both sides, and a gap is the entire
  point of the channel. Each vertex now carries the command that produced it, the recorder honours
  `defined` through d3's own generator, and an area records front-and-back per segment the way
  `d3.area()` emits it. The new `line-defined-gaps` fixture is the only one in the corpus with an
  interior `moveTo`.

- **An undefined point is not drawn.** With the comparison able to see it: the engine made the point
  that *broke* a series a subpath of its own, where `d3.line().defined()` drops it. Invisible under
  a butt cap, a round dot under a round one, at a coordinate the chart is saying it has no value
  for. And a subpath of exactly one point closes itself, which is a rule per subpath rather than per
  series — this was being suppressed for the whole series as soon as any break existed.

- **`scripts/check.sh` arms the Vega-Lite scene gate before running it.** The references were
  rendered at the last step, *after* the Gradle gate that needs them, so a single run armed the gate
  for the next one and never for the one printing "Green, and every gate ran" — 1126 cases skipping
  in silence. They are rendered first now, and reported as a gate of their own when `--fast` or a
  missing node skips them. `VegaLiteFixtureDifferentialTest` also fails on a *partly* rendered set
  rather than skipping most of itself.

- **The release workflow arms it too.** Its verify job never rendered the references at all, so
  every release since the gate was added published with it skipped in full — while the publish job's
  own comment said verify "has already run that comparison in full".

- **A release page cannot claim Maven Central coordinates that do not exist.** When the publish
  step's credentials are absent it skips, and the release job still tagged, pushed and wrote a page
  telling readers to add a dependency that resolves to nothing — and a tag cannot be moved, so the
  version was unreleasable afterwards. The job now reports whether it published and the notes say
  so. `--latest` is also computed rather than passed unconditionally, so a patch for an older line
  cannot move the badge backwards.

- **One `[api-snapshot-only]` marker no longer exempts a whole branch.** It was a substring search
  over every message on the branch, so a commit that re-recorded a snapshot for a cosmetic reason
  waved through a real API break in another commit. Each snapshot is now traced to the commits that
  touched it, and every one of those has to carry the marker.

- **`scripts/host-conformance.py` no longer counts a comment as a reader.**

- **The oracle's number corpus records what it meant to.** `record-number-strings.mjs` passed six
  expressions to one `push()`, which takes one — so five of six families were evaluated and thrown
  away, including the powers of two and the large integers, which is exactly where `String(x)`
  switches notation.

- **`eval-probe.js` and `transform-probe.js` pin determinism.** Without it `now()` answered the wall
  clock and `random()` an unseeded generator, so a probe of either was irreproducible — and a probe
  exists to be quoted in a comment or turned into a fixture.

- **`acorn` is pinned exactly**, in the oracle whose own rule forbids ranges.

- **A drag pans the Apple chart by the distance the finger moved.** The view divided the delta by the
  fit scale before dispatching, and `InteractionState.viewportOffset` holds a pan in surface pixels —
  `visibleViewport` is what divides. So at any fit other than 1 the chart moved by a fraction of the
  finger, and the further from 1 the fit the further the drawing lagged behind the drag. The Compose
  Multiplatform chart documents this rule beside its own dispatch and the Android View follows it.

- **`load("")` clears the chart even mid-compile.** The clear was synchronous while the compile was
  not: it emptied what the compile was about to write and the compile wrote it back, so a host
  emptying its editor was left looking at the previous chart — with `loading` stuck true, because the
  block that would have cleared it had already been counted and then cancelled.

- **A VoiceOver activation hits the mark the reader was on.** The synthesised tap applied the fit
  scale and neither the zoom nor the pan, while the frames a reader lands on carry both. So once the
  chart had been moved, activating a mark activated whichever one was drawn where it used to be.

- **A failed compile reports its own diagnostics.** `try?` gave nil on a throw, the previous
  document's diagnostics were left in place, and the failure message was read out of them — so a
  host was told a new document had failed for a reason belonging to the one before it.

- **Letter spacing is measured at the size it is drawn at.** The Apple engine applied the reader's
  text scale to the font and not to the kern, while the drawing applied it to both: at any Dynamic
  Type setting other than 1 a spaced label was laid out with one spacing and painted with another,
  and the layout that decides whether labels overlap had already used the smaller number.

- **`CoreTextTextEngine` locks the one thing it mutates.** Its header said it holds no mutable state
  and it holds `unresolvedFontFamilies`, inserted into from the measuring path — which
  `ChartSession` runs off the main actor.

- **A rectangle's image under a transform maps all four corners, on the Apple walk too.**

- **The Apple demo says what its loader actually does.** The paste screen claimed "no network
  loader" and the README said it installs `DenyLoader`; every session uses `VegaDataLoader`, which
  falls back to fetching from `vega.github.io`. A reader deciding whether it was safe to paste
  someone else's chart was being told the wrong thing about what that would fetch.

- **`scripts/host-conformance.py` no longer counts a comment as a reader.** The "read by" check was a
  substring match over whole source files, so deleting a conformance test's assertions while leaving
  the sentence above them describing what they used to check would have kept the gate green — the
  gate's own failure mode, in the gate. It matches inside string literals now, with comments stripped.

- **A continuous pan or pinch survives its own first pixel on Compose Multiplatform.** The chart's
  `pointerInput` was keyed on the viewport, and a `pointerInput` restarts its coroutine — cancelling
  whatever gesture is in flight — whenever a key changes. The documented wiring feeds
  `InteractionState.viewportOffset` back into the composable, so the first pan increment cancelled
  the detector that produced it: a drag was a sequence of one-increment gestures, each from a fresh
  centroid. The viewport is read through a `State` now and kept out of the keys.

- **A pinch on the Android View zooms about the reader's fingers.** `ScaleGestureDetector` reports
  its focus in raw view coordinates and those went straight through, while every other point the
  view dispatches has the placement's origin taken off. On any padded or centred chart the zoom
  pulled towards a point offset by exactly that origin. There is one conversion now and both
  dispatch sites use it.

- **A TalkBack activation hits the mark the reader was on.** The helper dispatched a tap in **scene**
  coordinates into a controller that reads placement-relative view pixels and then divides by the
  fit scale — so the two agreed only at scale 1, unpanned. A screen-reader user has no way to see
  that happen.

- **The drawn viewport's far corner comes from the placement.** It was the padding box's, so it was
  too large by the whole of the centring slack, all of it on the right and the bottom: an opaque
  scene background — Vega-Lite gives every chart `"background": "white"` — painted a margin down two
  of the four sides, a zoomed chart's content escaped there, and the fit scale used for drawing
  disagreed with the one reported to the host.

- **The built-in tooltip is drawn where the pointer is.** Its anchor is placement-relative and the
  canvas it is drawn on is not, so the bubble sat off by the placement's origin on every padded or
  centred chart.

- **TAB, ESC, HOME, END and the arrows are no longer swallowed.** `onKeyDown` returned true for all
  of them while the controller has no behaviour for a key and no event stream reaches one — a focus
  trap, and on a television, where the d-pad is the keyboard, a chart that could be entered and not
  left. The key is still reported on `ChartEvent`s.

- **A pan that ends says so, on both Kotlin hosts.** Neither dispatched `GesturePhase.ENDED` for a
  pan, and the Compose Multiplatform chart never passed `ended = true` to either callback — a
  parameter documented on both and dead on both. `ChartEvent.ViewportChanged` fires only on `ENDED`,
  so it never fired at all.

- **`onHover` is mouse and stylus only, as documented.** Every pointer move was reported, so a touch
  drag churned the hover state and the tooltip with it, sixty times a second, under the reader's own
  finger.

- **`onPlaced` fires when the placement changes rather than every frame.** It is called from the
  draw phase, and a host doing the documented thing with it — setting `controller.contentScale` —
  was writing to a `StateFlow` from inside a draw, which schedules the next frame.

- **A gradient-filled text mark draws its gradient on Compose Multiplatform, and a stroked one draws
  an outline.** The first fell back to solid black; the second was *filled* with the stroke's
  colour, which is heavier than an outline and solid where upstream leaves the counters open.

- **`MULTIPLY` is reported rather than approximated below API 29.** Android's
  `PorterDuff.Mode.MULTIPLY` is `[Sa*Da, Sc*Dc]` — *modulate*, not CSS multiply — so a blended mark
  over a transparent region vanished, on by far the most-used mode, on the devices where this file
  already promised to report rather than substitute.

- **An inline `imageResolver` or `fontResolver` no longer rebuilds the renderer every
  recomposition.** Both setters compare by identity and rebuild the renderer, and a lambda written
  at a call site is a fresh instance each time — so the image cache was emptied per frame and the
  "a URL is asked once, not once per frame" contract became its opposite for exactly the hosts that
  supply a resolver.

- **A font stack tries its concrete names before its generic.** A generic anywhere in the list
  preempted platform resolution of everything before it, so a device that *did* have the named face
  never drew in it.

- **A gradient is resolved against the same box on every renderer.** The Android View used the
  geometric rectangle where upstream, the SVG renderer and the Compose Multiplatform walk all use
  the stroke-widened bounds.

- **TalkBack is not re-announced on every frame of a pan.** The semantic tree was invalidated on
  every published snapshot; it is invalidated when what it *says* changes, and a moved frame is
  re-read by `ExploreByTouchHelper` without one.

- **A written date rolls over instead of throwing.** `{"month": 13}`, 30 February, hour 24 and date
  0 are all legal Vega-Lite, and all mean what the JavaScript date constructor means by them:
  upstream's `dateTimeToTimestamp` is `+new Date(...parts)`. Building a `LocalDateTime` from the
  parts instead threw `IllegalArgumentException` on every one of them, out of a public entry point,
  from a module that had no `try` in it. `JsDate` is that constructor written out — the rollover,
  the two-digit-year rule and NaN-rather-than-throw — and both `vega-lite` and `vega-expression`
  call it. Which fixes a second thing on the way: `datetime(99, 1, 1)` is February **1999** to every
  Vega renderer, and was the year 99 here.

- **The Vega-Lite compiler returns rather than crashing.** `compileJson` and `compile` are guarded,
  and `VegaLiteInput.toVega` guards its own parse. Two limits close the ways a document could reach
  a `StackOverflowError` deliberately: view nesting past 64, and more than 512 declared transforms —
  the second of which is not nesting at all, since each transform becomes a node in a chain that
  eight optimizer passes walk recursively. Upstream refuses the same documents, with a `RangeError`.
  A `repeat` grid is capped at 256 cells for the same reason: each cell is a whole compiled view.

- **An interval selection's written dates reach its store as numbers.** A store is a dataset, so
  upstream converts while compiling; the interval branch emitted the `{"year": …}` object raw, and
  the initial filtering compared a column of milliseconds against an object — false for every row —
  until the reader's first drag replaced the store.

- **A comma-separated event selector keeps every stream it names.** `{"on": "click, touchend"}`
  dropped the touch, silently, from the specification whose whole purpose in writing two was to have
  both. `Selection.on` is a list now and the emitted `events` is an array, byte-for-byte upstream's.

- **A signal rename no longer rewrites the data.** Folding two bin nodes renames the signals of one,
  and the rename is a substring replace over every string in the finished specification. A dataset's
  inline rows are the user's values, and one that happened to contain a generated name would have
  been quietly rewritten; the walk skips `values` and `datum` now.

- **A layer or concat member that is dropped says so.** A member that failed to parse, and a concat
  entry that is not an object at all, were both skipped in silence — so the chart came out a plot
  short with nothing said about which one. Upstream refuses the whole document; this reports and
  draws the rest, which is what this engine does everywhere else.

- **Two fallback diagnostics that were wrong.** The unsupported-transform message left out `bin`,
  `stack`, `timeUnit` and `impute`, all four implemented a hundred lines above it; the
  malformed-predicate message said parameters "are not implemented", and they are.

- **A stale compile cannot publish over a newer one.** Every entry point that recompiles —
  `setSpec`, `setSpecAsync`, `hostData`, `containerSize`, `setContainerSizeAsync` and the recompile
  an interaction triggers — now stamps a request number when the *caller asks*, and publishes only
  if it is still the newest. The asynchronous ones held a lock, so the compiles were ordered; the
  publishes were not, because each asked "am I finished?" rather than "am I still the answer?". A
  host that resizes while a specification is still compiling could be left looking at the earlier
  result. Two compiles running at once on one controller now also report `VEGA_COMPILE_CONCURRENT`,
  since they share one text engine and one signal table.

- **A URL is fetched once per document, not once per compile.** Every interaction here recompiles
  the whole specification and a compile resolves every dataset from scratch, so with a loader opted
  in a tap issued a blocking GET per `url` dataset — on the dispatching thread, with the loader's
  own timeouts — and a `{"type": "timer", "throttle": 500}` stream polled the network twice a
  second. `VegaChartController` now wraps the host's loader in a `CachingDataLoader`, cleared when a
  new specification arrives, because a new document is a new decision about what is behind a URL.

- **`stop()` stays stopped.** It cancelled the timers and the next publish started them again — any
  publish, and a host that keeps feeding `hostData` to a view it has torn down publishes constantly.
  A chart the host had explicitly stopped went on ticking with a repaint attached to every tick. The
  flag is a latch now, cleared only by `setSpec`/`setSpecAsync`.

- **A private address written as IPv6 is refused like any other.** `blockPrivateNetworks` read
  dotted quads, so `::ffff:169.254.169.254` — the cloud metadata endpoint in the mapped form every
  dual-stack socket connects straight through — was one notation away from being fetched.
  `::ffff:`, `64:ff9b::` and the `::` forms are unwrapped to the IPv4 address they carry, and
  `fec0::/10` joins the ranges that are refused. A public IPv6 address is still allowed: the rule is
  about reach, not notation.

- **A URL with no host, or a port that speaks another protocol, is refused.** `http:///x` parses
  with a host of `""`, which is not null — so it passed the null check and, under an empty
  allowlist, reached the transport with nowhere to connect but the local machine. And neither the
  allowlist nor the private-network rule looked at the port, so `http://host:25/` was an SMTP
  conversation whose first line a specification got to write.

- **A `Uri` writes an IPv6 literal back with its brackets.** The host is stored bare, because that
  is the form every policy rule wants, and it was written out bare too — so `sanitize` returned
  `http://2606:4700:4700::1111/x`, whose authority reparses with a port of `4700:4700::1111`.
  `sanitize` was returning something `load` would refuse.

- **A gesture carrying a number that is not a number is refused.** A NaN reaching the pan offset or
  the zoom anchor poisons every coordinate derived from it, and the failure then surfaces three
  layers away as a chart that draws nothing. Platform recognisers do produce these — a fling whose
  velocity divides by a zero time delta, a pinch whose two pointers land on one pixel — so it is
  reported as `VEGA_INTERACTION_UNSUPPORTED` and dropped.

- **A click reports the row its mark was built from.** The datum was read back out of the hit-test
  index by identity, which finds the *node*; the metadata carries the row, and it is the only thing
  that is right when two marks share a position.

- **A `window:` stream says it will not fire on its own.** Nothing in `VegaChartController` produces
  a window-sourced event, so a specification using the commonest idiom for a drag that continues
  outside the chart got a signal that never changed and no diagnostic. The watch is still
  registered — a host driving `EventDispatcher` itself can dispatch one, and does — but it is now
  reported.

- **Nothing throws, by construction.** The README stakes the whole diagnostic model on it —
  "nothing throws; a compile returns diagnostics" — and no public boundary had a catch-all or a
  depth cap, so a *specification* could take the host down seven different ways. Each of those is
  fixed where it was; `SpecCompiler.compileJson` and `compile` are now guarded as well, so the next
  one is a `VEGA_COMPILE_FAILED` diagnostic carrying the exception rather than a crash. Cancellation
  and `OutOfMemoryError` are deliberately not caught.

- **A time scale honours `domainRaw`, and nices from its bounded domain.** The time branch read
  `spec.domain` and consulted the raw domain only to suppress `nice`, so the whole ladder every
  other continuous scale climbs — raw domain, `zero`, the three `domain*` overrides, padding, nice —
  was computed and thrown away. `domainRaw` is how an interactive zoom publishes the exact interval
  it wants: the committed `overview-plus-detail.vg.json` fixture is that shape, and brushing the
  overview recompiled the detail panel with the full domain and rendered it unzoomed. A static
  compile passes the oracle because the brush signal is null at compile time, so the flagship
  interaction was inert with nothing to read. And the `nice` step re-derived from the *original*
  domain, discarding `domainMin`/`domainMax` and the padding computed immediately above it —
  Vega-Lite defaults every temporal scale to `nice: true`, so a VL `scale.domainMax` on a time axis
  silently showed the whole span.

- **A gradient legend's `values` need not be numbers.** `"values": ["2020-01-01"]` on a continuous
  colour scale — the natural way to write date stops — cast straight to `VegaValue.Num` and threw a
  `ClassCastException` out of the public `compileJson`. Unreadable entries are reported and left
  out.

- **A `tickCount` of a billion is clamped and said so.** Nothing bounded it, so it was an
  out-of-memory error on the way to building the list, or a billion-iteration walk-down before
  that. Upstream hangs on the same specification, so the limit is named in the diagnostic rather
  than hidden.

- **A mark tree nested past 64 groups is a diagnostic.** A group is the only construct that nests
  and it nests by recursion, so a machine-generated document a few thousand deep was a
  `StackOverflowError` — an `Error`, caught by nothing typed, unrecoverable on Kotlin/Native. The
  deepest nesting in the whole fixture corpus is three.

- **A projection is readable from a mark's `encode` block.** `SignalScope.withDatum` carried every
  field except the projections, so `{"size": {"signal": "4 * geoScale('p')"}}` reported
  "projection 'p' is not defined" once per compile and left the channel unset. Every geo fixture
  passed, because none of them calls a geo function inside `encode`.

- **A sort over a field some rows lack no longer throws.** A comparator that answers zero for a pair
  it cannot order is not a total order, and the JVM's TimSort detects that and throws
  `IllegalArgumentException: Comparison method violates its general contract!` once there are 32 or
  more items. Both sort paths fall back to declaration order, which is the order stability would
  have given anyway.

- **A missing scale is reported once, not once per row.** A 10,000-row mark produced 10,000
  identical ERROR diagnostics and buried everything else; `reportOnce` was in the same file, unused
  by any of the three per-datum reports. Unparseable colours and unpositionable scales are reported
  once too.

- **Diagnostic codes say what happened.** Codes are a documented public contract, and several were
  semantically wrong: a *load failure* reported `VEGA_PARSE_UNKNOWN_PROPERTY`, which says the
  document is at fault; an image with no size reported `VEGA_EXPORT_IMAGE_UNRESOLVED`, a code about
  export that a compile has no business emitting; "the scale was not built" reported
  `VEGA_SCALE_UNSUPPORTED_TYPE`, which says this engine has no such scale type. Around thirty
  unrelated runtime conditions shared one parse code. See the Added section for the eight new ones.

- **`autosize.contains: "padding"` with padding wider than the size says so.** The plotting area
  comes out negative — upstream's does too, probed — and nothing said why the chart was empty.

- **One font-weight parser, not three.** `MarkEncoder`, `TitleBuilder` and `GuideStyle` each had
  their own and they had drifted: `bolder` was 700, 800 and 700, and two of the three read a numeric
  string while the third answered 400 for it, so a title and an axis label written with the same
  weight came out at different weights. `bolder` and `lighter` are **relative** to the inherited
  weight, which in a chart is the initial 400, so CSS Fonts 4's table gives 700 and 100; `lighter`
  was 300 everywhere, a value the table does not contain.

- **A non-position scaled channel reads its `signal`.** One of the two readers of the same rule had
  drifted and skipped it, so `{"scale": "ord", "signal": "…"}` on a non-position scale silently lost
  its value while the position path eighty lines away read it.

- **`fontStyle: "oblique"` says what it drew.** It is a slanted upright face, which no text engine
  here can ask a platform for; it was drawn upright and silently, in a file where `strokeCap` and
  `strokeJoin` report an unknown value two hundred lines down.

- **`facet.aggregate.cross` is capped.** The product of the dimensions' distinct values was
  unbounded: two columns of a thousand values each is a million fully compiled cells.

- **Thirty orphaned documentation blocks were reattached to the code they describe.** Each was a
  KDoc block sitting above a *different* declaration than the one it documents — the function it
  belonged to had moved and the comment had not — so `AxisBuilder`'s explanation of `validTicks`
  documented `offsetOf`, and `SpecCompiler`'s class comment described a compiler that could not
  draw legends or titles, which two thousand lines had been contradicting for several releases.

- **A group's opacity paints its panel and is not inherited, in the SVG export too.** `opacity` was
  emitted on the `<g>` container, which composites the whole subtree — so a half-opaque group drew
  its opaque children at half, and an `opacity: 0` group made its children **vanish**. Every canvas
  renderer here does the opposite and documents it, and so does upstream: probed by rendering a
  half-opaque group with an opaque child through `view.toSVG()`, which comes back
  `<path class="background" … opacity="0.5"/>` with the child untouched. The renderer's own test
  said all this and could not see it, because "exactly one element carries an opacity" was
  satisfied by the container just as well as by the panel.

- **`zindex` decides paint order everywhere, not only in the export.** `paintOrder` reorders a
  mark's items by their `zindex`, its own comment says every renderer has to apply it, and only
  `SvgRenderer` did. So a raised mark was on top in an exported file and underneath on every screen
  — and the hit index, which numbers its entries in walk order, sent the tap to the mark drawn
  *below* it. The scene walk, the hit index, the Android canvas renderer, the Compose Multiplatform
  walk and the Swift walk all reorder now.

- **Four ways a mark could be visible and untappable.**
  - A fully transparent **group**'s children were pruned from the hit index while every renderer
    drew them.
  - The broad phase was gated on `boundsTolerance` alone, so `strokeTolerance` was unreachable past
    it: `Mouse` has a `boundsTolerance` of 0, and on an axis-aligned rule — whose bounds *are* its
    stroke width — its 2 px tolerance was effectively zero.
  - A fill was picked with the **even-odd** rule while every renderer painted it with **nonzero
    winding**, so a tap on the visibly solid centre of a self-intersecting outline missed.
  - A `path` with `fillOpacity: 0` lost its interior. `isPointInPath` never looks at alpha, so a
    transparent fill is the idiom for an invisible tap target; `hitsRect` already said so and cited
    upstream, and the branch beside it was testing `isVisible`.

- **A multi-line label is exported where it is drawn.** The export set a `dominant-baseline` on the
  `<text>` element, which is a **per-line** instruction, so a three-line label with
  `baseline: middle` had each line centred on its own `y` and the block came out
  (n − 1)·lineHeight/2 lower than every canvas renderer draws it. The one offset from the anchor to
  the first baseline is folded into `y` now, which is the rule the canvas renderers apply and the
  shape upstream emits.

- **A `javascript:` link does not survive into an export.** An `href` is a specification-controlled
  string and this project's threat model treats a specification as untrusted, so escaping it and
  writing it through produced a file that is clickable the moment a browser opens it. Upstream
  sanitizes the same string — `loader.sanitize(href, {context: 'href'})`, whose allowlist is now
  transcribed in `isSafeHref` — and refuses this set; a refused link is reported as an
  `SVG_HREF_REFUSED` warning and the mark is still drawn.

- **A control character no longer makes an export unreadable.** XML 1.0 has no way to write a C0
  control character, not even as a numeric reference, so one stray byte in a data-derived label
  made the whole file malformed and a viewer refused all of it.

- **A group with a fill and no size paints nothing**, which is what upstream paints — `M0,0h0v0h0Z`,
  probed. Falling back to the clip rectangle filled the whole clipped region instead.

- **A quoted font family keeps its comma.** `"Foo, Bar", serif` names two families and was being
  split into three, none of which a host could answer.

- **One gradient definition, however many marks share it.** The `<defs>` key carried the node's
  bounds, which the emitted `<linearGradient>` does not mention, so two marks of different sizes
  with the same gradient produced two identical definitions.

- **The canonical snapshot can see eight more things.** ADR-0008 calls it the level-2 regression
  check, and a property it does not write is a property it cannot check: `dashOffset`, `miterLimit`,
  the four **per-corner** radii, `blendMode`, a symbol's custom path, an image's `align`, `baseline`
  and `smooth`, an item's `href` and its `zindex` were all invisible to it. It also recorded
  `effectiveCornerRadius`, which is a different clamp from the `Corners.of` every renderer draws
  with — a number nothing draws.

- **`window` annotates duplicate rows separately.** Results were keyed by the row itself, and
  `VegaValue.Obj` is a value class over a map that compares structurally — so two rows that happen
  to be identical were one key and collapsed onto the last one's answer. `[{v:1},{v:1}]` with
  `ops:["sum"]` came back as `[2, 2]` where upstream answers `[1, 2]`, and `row_number`, `lag` and
  `lead` were equally wrong. Duplicate rows are ordinary; none of the fourteen replayed window
  vectors has one. It groups positions now, which is what `stack` already did and says why.

- **The aggregate cell sorts values into upstream's three boxes, not two.** `add` is
  `if (v == null || v === '') { ++missing; return } if (v !== v) return; ++valid`, and every
  boundary in it was in the wrong place:
  - the **empty string is missing**, and was entering the numeric list as a valid 0 — a dirty CSV
    column of `""` dragged every mean toward zero;
  - a **NaN is in neither box**, and was being counted as missing;
  - a value that merely *coerces* to NaN is **valid** and poisons what is computed from it: the sum
    of `[1, "abc"]` is NaN upstream and was 1 here, a total that silently omitted the row it could
    not read;
  - an **infinity is valid** and takes the extreme, and was being filtered out;
  - `m.valid ? … : undefined` guards every numeric operation including `sum`, so a group with no
    valid value has **no sum property at all** rather than a 0 — which passes an `isValid` filter
    that upstream's answer does not. A comment here claimed upstream reports 0; it was probed
    false, and the code followed it.
  - `variance`, `stdev` and `stderr` need two values and `variancep` and `stdevp` need one, so the
    sample forms over a single value are absent rather than NaN;
  - `min` and `max` track the extreme over the **raw** values with JavaScript's `<`, so a string in
    a numeric column never displaces a number rather than making the answer NaN;
  - `argmin` and `argmax` reach their answer by a different route — `extentIndex` over every stored
    row — and an infinity or a non-numeric value takes part in it, where both were skipped.

- **`joinaggregate` can compute a confidence interval.** No bootstrap closure was passed, so
  `Measure.compute` had nothing to ask and `ci0`/`ci1` wrote null onto every row of the group,
  silently — and the error bars they exist for were drawn nowhere.

- **`stack`'s `center` offset runs one cursor.** Upstream's `stackCenter` starts at
  `(max - sum) / 2` and advances by the absolute value; splitting it into positive and negative
  cursors, as `zero` correctly does, made a group holding both signs grow in two directions from
  the centre line. `[3, -5]` spans `[0,3]` and `[3,8]` upstream and spanned `[0,3]` and `[0,-5]`
  here; the one committed `center` fixture is all-positive, where the two rules agree. And
  `normalize` over a group summing to nothing produces NaN — `1/0` times `0` — which draws nothing,
  where guarding the zero drew a band of zero-height rectangles.

- **`pie` no longer corrects its input.** A negative value runs backwards over its neighbour
  upstream and a zero total divides by zero; taking the absolute value and guarding the total
  showed a plausible chart where upstream shows a broken one the reader would have asked about.

- **Eight more places a transform disagreed with upstream**, each probed:
  - `bin` writes **NaN** for a value that coerces to NaN and null only for a genuinely absent one —
    the very distinction the file's own header stresses for the out-of-extent infinities;
  - `extent` lets an infinity take the extreme and then answers `[null, null]` with a warning, as
    upstream's "Infinite extent" does, rather than reporting the finite extent of a column upstream
    refuses to report one for;
  - `pivot` keeps a **null** key, which upstream names `"null"`, and orders its columns by value
    rather than lexicographically by name — `1, 2, 10` and not `1, 10, 2`;
  - `ntile` and `nth_value` are refused without a parameter greater than zero, as upstream refuses
    them, instead of defaulting to 1 and turning `ntile` into a column of ones;
  - `countpattern` compiles its pattern through the **ECMA-262 engine** the rest of the codebase
    adopted for exactly this — it is the one transform that compiles a pattern a specification
    wrote, and Kotlin's `Regex` *throws* on `x{` and `[]`, two ordinary browser patterns;
  - a force `link`'s `distance` and `strength` expressions read the **link's row**, as upstream's
    `d => v(d, _)` does; they were evaluated against nothing, so `datum.weight` was NaN for every
    link and the springs all came out the same length;
  - `compareFieldValues` is `vega-util`'s `ascending`, so a pair it cannot order — a string against
    a number — compares equal and keeps its place, rather than falling back to a lexicographic
    comparison that looked more helpful and ordered a mixed column differently;
  - a hierarchy layout's `as` names what it names, positionally, instead of being ignored unless it
    was longer than the default list.

- **The voronoi predicate's scratch buffers are confined to one triangulation.** `Orient2d` was a
  singleton holding one set of expansion buffers, so two layouts running at once — two compiles on
  two threads, which is what the controller's async path does — wrote into each other's expansion
  and produced a triangulation that is not a triangulation of either point set.

- **`Dataflow.kt` stops advertising an engine that does not exist.** Its `ChangeSet`/`TupleId`
  contract has no consumer outside its own tests, and `TupleId` promised that identity is
  "preserved across incremental updates" — which nothing implements. Marked
  `@InternalAsterVegaApi`, so a host reading the surface finds a plan rather than a promise.

- **A signal is a dependency even when a datum field shares its name.** `collectSignals` removed a
  member-access property name **by name** from the whole expression, so `"year == datum.year"`
  reported no dependency on the signal `year` at all. `DataflowOrder` then resolved the expression
  before the signal existed and never re-evaluated it after: a slider bound to `year` moved
  nothing, with no diagnostic, because from the compiler's point of view the expression did not
  mention it. The removal was undoing something that never happened — the AST walk does not descend
  into a non-computed property — so it is gone.

- **`datetime(x)` with one argument is a time value, not a year.** Upstream's codegen is
  `datetime: 'new Date'`, so `datetime(datum.epochMillis)` — a documented idiom — is that instant.
  Reading the first argument as a year regardless made it the year 1.6 trillion, `toInt()`
  saturated on the way, and `LocalDate` threw an `IllegalArgumentException` out of a public
  compile, which every catch site in the engine is too narrowly typed to see. A one-argument
  `datetime` is now a time value (a string is parsed, as `new Date` parses one), the calendar
  constructor starts at two arguments, and a year outside the calendar is an Invalid Date rather
  than an exception. `utc(x)` keeps reading a year, because `Date.UTC` does.

- **Three ways a specification could crash the host are diagnostics.** `data()` with no arguments
  raised `NoSuchElementException`; `regexp('(')` raised the regular-expression engine's own syntax
  error from a field initializer — the exact failure class its KDoc says that engine was adopted to
  end — and a deeply nested expression raised `StackOverflowError`, which is an `Error`, is caught
  by nothing typed, and is unrecoverable on Kotlin/Native. All three now produce the ordinary
  diagnostic, and the parser counts its depth (256 levels; the deepest expression in the whole
  fixture corpus nests eight).

- **`quantileNormal(0)` is −Infinity.** `erfInverse` returned from its last branch instead of
  falling through to upstream's `p * x`, so the sign of the input was lost: the lowest rank of a QQ
  plot was drawn at the *top* of the chart, and `quantileLogNormal(0)` was +Infinity where upstream
  answers 0.

- **`span` of nothing is 0.** Upstream's is `(+a[a.length-1]) - (+a[0]) || 0`, and the `|| 0` is
  the whole of it. `span(domain('x'))` over a scale with no data answered NaN, which poisons every
  layout signal computed from it.

- **`utcOffset` answers a date.** It was registered twice and the second registration won,
  answering a number — so `isDate(utcOffset(…))` was false while `isDate(timeOffset(…))`, its
  documented twin, was true.

- **A `Date` behaves like an object, because it is one.** `datetime(0)` is truthy (it was falsey,
  so `if(datum.when, …)` took the wrong branch for exactly one instant in history and for every
  date that failed to parse), `'' + datetime(t)` is the date string rather than the epoch
  milliseconds a tooltip was showing, and a date is never `==` or `===` a number. Relational
  comparison stays numeric, because `<` asks `ToPrimitive` for the number hint.

  `String(date)` is ECMA-262 21.4.4.41's form — `Thu Jan 01 1970 01:00:00 GMT+0100`, in English,
  in the host's own zone as a browser prints it. One thing is missing and the specification is why:
  an implementation *may* append a parenthesised zone name and V8 does, and producing it needs CLDR
  data that is not available on every target this engine compiles for.

- **Eleven more places the expression engine disagreed with JavaScript**, each probed against the
  pinned upstream rather than reasoned about:
  - `sort()` is vega-util's `ascending`, so two strings compare lexicographically and everything
    else compares numerically. Comparing everything-but-two-numbers as text sorted an array of
    dates spanning a digit-count boundary backwards.
  - `clampRange` normalizes a descending range before clamping it, which is what a reversed
    y-domain feeding pan or zoom hands in.
  - `inrange`'s third and fourth arguments are **inclusivity** flags, and were being ignored — so a
    brush that deliberately excluded its upper end selected the row sitting exactly on it.
  - `timeSequence` with a step that is not a positive whole number is `[]`. A negative one walked
    *downwards*, away from `stop`, and emitted a hundred thousand timestamps before the guard
    stopped it.
  - `ToInt32`/`ToUint32` wrap modulo 2^32 rather than saturating at ±2^63, so `1e20 | 0` is
    1661992960 and not −1.
  - A property key is a **string**: `[10,20,30][1.5]` and `[10,20,30]['01']` are undefined, where
    coercing the key to a number read element 1 for both.
  - An array or a date against a primitive primitivizes to a **string**, so `[1,2] == '1,2'` is
    true where comparing numerically said false.
  - `clamp(5, 10, 0)` is 10: upstream composes `max(min, min(max, value))` and does not correct
    swapped bounds.
  - `hypot` scales by the largest magnitude before squaring, so `hypot(1e200, 1e200)` is
    1.41e200 rather than Infinity.
  - `round` keeps a negative zero and no longer rounds the tie's lower neighbour up:
    `round(0.49999999999999994)` is 0.
  - `parseInt('0xFF')` is 255 (an omitted radix is 0, not 10, and 0 means the prefix decides) and
    `parseFloat('Infinity')` is Infinity.
  - `format(null, spec)` is the string `"null"`, as its `timeParse` sibling already was.

- **Three JavaScript string escapes were silently producing the wrong text.** The lexer's fallback
  is the identity, so `'\x41'` came out as `"x41"`, `'\u{1F600}'` as `"u{1F600}"`, and a line
  continuation put a newline into the string. And a **no-break space** is JavaScript whitespace and
  is not Kotlin's, so an expression copied out of a rendered web page failed with
  `Unexpected character ' '` — two characters that look identical in a diagnostic. U+FEFF, which is
  what a UTF-8 byte-order mark decodes to, is whitespace now for the same reason.

- **A field a row does not have is `undefined`, not `null`, and the difference is the chart.**
  `Number(null)` is 0 and `Number(undefined)` is NaN, so a filter `datum.x < 10` over rows that
  have no `x` at all **kept** every one of them where upstream drops them — ordinary dirty data,
  the opposite answer, and no diagnostic. The value model carried one absent value and it coerced
  as `null`.

  Everything that follows from the distinction follows now: `'' + datum.missing` is `"undefined"`
  rather than `"null"`, `undefined == null` is true while `undefined === null` is false,
  `isDefined` answers **true** for a field that is present and null (its whole job, and it
  answered false), `isValid` and `toNumber`/`toString`/`toBoolean` screen with the loose
  comparison that covers both, and `indata` answers `undefined` for a value no row carries rather
  than a `null` standing in for one.

  One function must *not* treat them alike and now does not: upstream's `timeParse`/`utcParse`
  wrapper screens with `value === null`, so `timeParse(datum.nul, '%Y')` is the string `"null"`
  and `timeParse(datum.missing, '%Y')` is null. Probed rather than reasoned about, like every
  other expectation in `UndefinedSemanticsTest`.

  Reading a property **of** nothing still differs from upstream, deliberately and now in writing:
  JavaScript throws a `TypeError` and takes the whole chart down, and this answers `undefined`.

- **A bracket followed by a dot reads the field behind it.** `"field": "coordinates[0].lat"` —
  the ordinary shape of a GeoJSON-derived row — resolved to nothing at all, so the mark was not
  drawn and nothing said why. `parseFieldPath` added an empty segment for the `.` after the
  closing bracket, and a lookup through an empty segment misses by construction.

  The whole function is now a transcription of vega-util's `splitAccessPath`, which is what every
  upstream field accessor is built from, rather than a re-derivation of what the notation looks
  like it means. The re-derivation was wrong in three more ways the original explains: `a..b` and
  `.a` were two segments and one where upstream reads one and one, a quoted bracket ended at the
  next `]` rather than at its own closing quote (so `a["b]c"]` was cut in half), and a quote was
  honoured anywhere in a bracket rather than only where upstream honours one. One divergence is
  kept deliberately: upstream *throws* on an unterminated bracket or quote, and a field path is
  data — often pasted data — so the remainder becomes a literal segment and the lookup misses.

- **Numbers in emitted JSON are written the way `JSON.stringify` writes them.** `VegaJson.write`
  fell back to the platform's `Double.toString` for any value that was not a small integer, under
  a comment claiming JavaScript's rules. The platform's rules are not JavaScript's — it switches
  to exponential notation at 10^7 rather than 10^21, and writes `1.5E-6` where JavaScript writes
  `0.0000015` — and, being the platform's, it answers differently on each Kotlin/Native target, so
  the same value was not even the same text on two of the five hosts that emit it. It goes through
  `Decimals.jsString` now, which is the same specification the rest of the engine prints with.

- **A signal and a dataset say what they cannot honour.** Every other block in `SpecParser` names
  the properties it consumes and reports the remainder; these two read the handful they knew and
  dropped the rest in silence, against the class's own "nothing is silently dropped". Four
  properties were disappearing: a dataset's `on` triggers and `async`, and a signal's `react` and
  `push`. `push` is the expensive one — this repository's own Vega-Lite compiler emits
  `"push": "outer"` for a faceted selection, and a group's signals are resolved into a copy of the
  enclosing scope, so the name was shadowed inside the group and the outer signal never changed.
  Each now says that, by name, with its JSON path.

- **`%s` floors the epoch instead of truncating it.** d3-time-format writes
  `Math.floor(+d / 1000)`; a division that truncates toward zero is a second late for every
  instant in the half-second before an epoch second, which before 1970 is the whole axis. `%Q` and
  `%s` also write their number through `Decimals.jsString` now rather than through a `Long`, for
  the same reason the JSON writer does.

- **A `SpecParser` may be used twice.** It is public, its name is a verb, and it accumulated: a
  second specification came back carrying the first one's diagnostics and read the first one's
  `config` for any block it did not set itself. Each `parse` and `parseJson` starts from nothing.

- **One specification names one font on every host.** A specification writes a CSS stack —
  `"Noto Sans, Chart Sans"` — and `TextStyle.fontFamily` carries it whole, so each text
  engine had to split it. Each did something different: the Compose Multiplatform engine
  read the whole stack and let any entry match, the Apple renderer offered its resolver the
  **first** entry only and nothing at all when that was a generic, and the Android view
  offered the **unsplit string**. A host that registered one face under one name got that
  face on one renderer and the platform default on the others, from the same chart.

  `FontStack` in `vega-scene` is the rule once — split on commas, trim spaces and quotes,
  offer each entry in order until one answers — and all four renderers read it, the Swift
  one through the exported framework rather than restating it.

  **A generic is now offered to the resolver too.** The Apple renderer skipped one, on the
  stated grounds that answering it would draw differently there than on the Kotlin
  renderers; the Compose registry is consulted before its generic mapping, so it was
  already answering them and the reasoning had it backwards. A host that registers
  `sans-serif` has said what its sans is. (#123)

- **Every renderer says which font it could not find.** `unresolvedFontFamilies` is on the
  Android and Apple text engines now, as it has been on the Compose Multiplatform one:
  both platforms answer an unknown family with a default face, which is legible, is not
  what the specification asked for, and was **silent**. Two of the three renderers falling
  back without saying so is a fair part of why they disagreed about reading a CSS stack for
  as long as they did. A stack that ends in a generic is not a miss — it asked for the
  reader's default and got it — and neither is a family the host answered, whatever face it
  answered with. (#123)

- **`ChartGestures.none` claims no touches, as it always said it did.** It documented
  itself as "the same as passing no session", and hit testing was gated on whether a
  session was present rather than on the gesture set — so a chart with a session and
  `.none` still took touches from the scroll view around it, which is the exact symptom
  0.2.0 fixed for the no-session case. A host following that sentence had to read the
  source to find out why its page stopped scrolling.

  One respect is deliberately *not* the same, and the documentation now says so: a reader
  using VoiceOver can still explore the chart and activate a mark, because activation goes
  through an accessibility action rather than a gesture and a session is what makes it
  work. Pass no session for a chart that is inert to everything. (#124)

### Performance

- **The Android draw path allocates per *pattern*, not per mark per frame.** A `DashPathEffect` and
  three lists for every dashed node, and a gradient shader plus two array copies for every
  gradient-painted node, were built on every frame — against a file header stating that it allocates
  nothing per mark. Both are cached by what they are built from, bounded, since both come from the
  specification rather than from the data.

- **The Compose Multiplatform draw path stops re-shaping text and rebuilding paths every frame.**
  `rememberTextMeasurer()` defaults to eight cached layouts, which is the number of labels on a small
  axis, so every run past the eighth was shaped from scratch per frame; and each mark's path was
  re-transformed per frame although the `PathData` behind it is the same object. Both are cached, the
  second keyed on the path's identity.

### Internal

- **One contract, checked on every host.** `scripts/host-parity.py` checks a seam *exists* on
  each surface; it cannot check that two engines agree about what to do with it, and that is
  where every host defect in this release came from — three engines read a CSS stack three
  different ways behind a matrix that said all four had `fontResolver`. A signature does not
  say how a stack is read.

  `test-fixtures/host-conformance` writes the agreement down instead: one golden per seam, read
  by every engine that implements it, in the shape `test-fixtures/scene-walk` already uses. Three
  seams so far — how a font stack is walked, when an image resolver is asked for a url, and where
  a scene is placed in a slot. `scripts/host-conformance.py` (a `check.sh` gate) checks that each
  golden is read on every side, because a golden wired to one host leaves the disagreement as
  invisible as before while looking like coverage.

  Designing it found a fourth divergence before a line of it ran: the Compose Multiplatform engine
  called `fontFamilyResolver` once with the whole stack where the other two called it per entry, so
  the same host closure had to be written differently per renderer. It now matches.

  The conformance goldens are declared as test-task inputs, alongside the differential and
  scene-walk fixtures. Found the hard way: a deliberately broken `placement.txt` was saved and
  `jvmTest` reported *up to date*.

## 0.4.0

### Changed

Three of these break a Swift host that compiled against 0.3.0. They are first for that reason.

- **Fifty engine-internal members now require opt-in.** `@InternalAsterVegaApi` marks the
  declarations that are `public` only because Kotlin has no cross-module `internal` — the
  dataflow's `publishesSignal`, the expression evaluator's scope hooks, one AST accessor.
  Calling one from outside the engine is now a compile error unless you
  `@OptIn(InternalAsterVegaApi::class)`, and opting in means accepting that they may change
  in a patch release. **Source-breaking** for anyone who was calling them; nothing in this
  repository was.

- **`ChartSession.selectedNodeIds` hands out numbers**, `Set<Int64>` rather than
  `Set<AnyHashable>`. It carried opaque boxes because nothing could unwrap one, with a comment
  saying "opaque is enough here — the set is handed straight back to the engine". That stopped
  being true, so a host can read a selection now instead of only relaying it. **Breaking for a
  Swift host that stored the old set**; `ForeignNodeId.setOf(values:)` converts back where the
  engine wants its own form.

- **`ChartSession` exposes `hoveredNodeId` and `focusedNodeId`**, as numbers. Neither was
  reachable at all: the session published a selection and nothing else about the interaction
  state, so a host drawing its own hover affordance had to reach past it to the controller. (#120)

### Added

- **A Swift host can read a node id that arrived boxed, and a datum whose shape it does
  not know.** `ForeignNodeId` and `ForeignValue` join the five `Foreign*` accessors that
  already exist for the same reason: a Kotlin `value class` has no Obj-C representation, so
  the questions a host asks are given plain functions instead.

  `ForeignNodeId` covers the positions where a `SceneNodeId` **boxes** — a nullable one
  (`InteractionState.hoveredNodeId`, `focusedNodeId`) and a collected one
  (`ChartSelection.nodeIds`) — with `valueOrNull`, `values`, `setOf` and `noneValue`. A
  *non-null* id was already readable and is deliberately not wrapped: Kotlin/Native unwraps
  it to an `Int64`, so `SceneNode.id` crosses today under the name **`id_`**, renamed to
  avoid Obj-C's `id` keyword.

  `ForeignValue` gives `keys`, `count`, `at`, `get` and a `kind` naming the shape, plus
  `string`, `number` and `boolean` that **do not coerce** — `asString` renders a number, a
  boolean and an object all as text, so a host could not tell a field that held `"3"` from
  one that held `3`. (#120)

- **A host can draw its own legend for a banded scale**, through `ForeignScale`. The numbers
  a legend is built from — where the buckets cut, what labels them, where a value sits along
  the bar — are declared on `BinnedScale` with **default bodies**, and an Obj-C protocol
  cannot carry a default, so Kotlin/Native left them out: a `QuantizeScale` reached Swift
  with `domain`, `name` and `invertExtent` and nothing else. Nothing inside the engine
  noticed, because the engine draws its own legends. `legendExtent` is split into two
  functions rather than crossing as an opaque `KotlinPair`, and an unbounded bucket end
  answers **null** rather than zero — a cut point at 30 says nothing about how far below it
  the first bucket reaches. (#120)

### Internal

Not changes to the engine, and listed because they change what a review can catch.

- **What does *not* reach a foreign host is enumerated and gated.**
  `scripts/foreign-coverage.py` reads the committed ABI dumps against `foreign-api.txt` and
  records every public member with no foreign counterpart, each with a reason: 50 marked
  internal, 27 reachable through a `Foreign*` accessor, **0 unexplained**. A member that
  stops crossing without a recorded reason fails the build and says what to do about it.
  Three adopter reports in a row were that one defect — a type crossing while the part worth
  reading stayed behind, with nothing failing.

- **The host matrix in `README.md` is derived rather than asserted.**
  `scripts/host-parity.py` checks every seam against every host's recorded surface, and
  `check.sh` runs it. The table was written by hand, and both seams an adopter reported
  missing were absent from a host while it called the shape deliberate.

## 0.3.0

### Changed

Three of these change what an existing host sees. They are first for that reason.

- **A locale gets one date, whichever grammar the document was written in.** Vega derived
  a bucketed axis's format from the locale's own `%x`; Vega-Lite read only the field
  *order* off it and rebuilt the entry from its own directives. So the same `VegaLocale`
  produced `21-05-2026` on a Vega chart and `21 mei 2026` on a Vega-Lite one, Spanish lost
  its `de`, and `%b %d, %Y` came back without its comma — the derivation
  `timeUnitSpecifierOverrides` documents, disagreeing with the code that implemented it.
  Both paths now derive through `VegaLocale.timeUnitSpecifiers`.

  **This changes what a host-supplied locale draws.** A locale whose `%x` is numeric now
  gets a numeric month where Vega-Lite's own table would have written a name — `21-05-2026`
  rather than `21 mei 2026`. A host wanting the name states `year-month-date` in
  `timeUnitSpecifierOverrides`, which is the same lever as before and now wins for *every*
  key it names: a stated `month-date` used to be honoured on a Vega chart and silently
  dropped on a Vega-Lite one.

  `VegaLocale.EnglishUS` states its tables rather than deriving them, so it is untouched and
  all 283 Vega-Lite fixture comparisons are unmoved. `dateFieldOrder` remains, for a host
  that wants the order without the pattern; it is no longer how a specifier is derived. (#97)

- **The Android view centres a chart, as the other three renderers already did.** A scene is
  scaled to fit, so a slot of a different aspect ratio leaves a strip along one axis;
  `VegaChartView` put all of it on the right and the bottom while the Compose Multiplatform
  and SwiftUI charts split it evenly, so the same chart in the same slot sat in a different
  place depending on the host. **This moves existing Android charts** — by half the slack, and
  only where there is any: a view measured at its own preferred size is unmoved, which is most
  of them, and a chart given `match_parent` on an axis shifts by half of what was empty.
  Drawing, hit testing and the accessibility frames all read the one `placement()`, so they
  moved together rather than needing four edits. (#99)

- **The placement type moved to `vega-scene`**, the module every renderer already depends
  on, as `ScenePlacement`. `dev.aster.vega.compose.mp.ChartPlacement` is a typealias now, so
  Kotlin source keeps compiling; code already compiled against the old class will not link,
  since a typealias is resolved at the call site.

  It is **not** called `ChartPlacement` in Kotlin, and that is the Obj-C boundary rather than
  taste: `vega-scene` is exported to the Apple framework under a flat namespace, so that name
  would collide with the Swift package's own `ChartPlacement` and every Swift host would fail
  with "'ChartPlacement' is ambiguous for type lookup". `@HiddenFromObjC` is Kotlin/Native-only
  and the file compiles for the JVM too. The Swift struct is unchanged. (#99)

### Added

- **A Kotlin host can tell a failed compile from one that has not happened**, through
  `ChartState.failure`. A compile that produces no scene deliberately keeps the previous
  snapshot — a reader holds on to what they were looking at — which left nothing on the
  state saying a failure had occurred, so a host wanting its own "this chart cannot be
  drawn" copy had to infer it from the diagnostics. That inference is wrong in both
  directions: `PARSE_NOTHING_TO_DRAW` is INFO by deliberate choice, and a document can
  report errors and still draw a chart the reader can see. It is now stated: the first
  ERROR or FATAL diagnostic's message where a compile drew nothing, a plain sentence
  where nothing said anything more useful, and null again after the next compile that
  draws or any `setScene`. The Swift `ChartSession.failure` has carried exactly this
  since 0.2.0, so the same host logic is now expressible on both platforms. `ChartState`
  gains a fourth constructor parameter, defaulted, which changes its Obj-C initialiser
  selector; nothing in this repository constructs one. (#100)

- **`vega-compose` reaches the seams the view underneath already had.** `VegaChart` took a
  controller or a scene, a modifier and `onEvent`, and nothing else — so a host on the
  View-based artifact could not register a font family, raise the accessibility threshold or
  turn off the built-in tooltip, though `VegaChartView` has all three and the Compose API is
  a wrapper around that very view. `fontResolver`, `accessibilityMaxExposedMarks` and
  `tooltipsEnabled` are now parameters on both overloads. `onEvent` stays last, and anything
  added later goes before it: Kotlin binds a trailing lambda to the final parameter, so
  `VegaChart(controller) { … }` means `onEvent` only while `onEvent` is last. Pinned by
  `CallShapeTest`, which `scripts/check.sh` now compiles — it never compiled any
  `androidTest` source set before, so four of them could have stopped compiling unnoticed.
  (#99)

- **The Android renderers have an image seam at all.** `AndroidCanvasSceneRenderer` has
  taken an `AndroidImageResolver` since it could draw an `image` mark, and nothing outside
  the module could set one — so every image mark on a View or Compose host resolved to
  nothing and reported `EXPORT_IMAGE_UNRESOLVED`. The fix that gave the Compose
  Multiplatform renderer a resolver for 0.2.0 reached the Swift view and that module, and
  not this one. `VegaChartView.imageResolver`, `onUnresolvedImage` and `clearImageCache()`
  are now public and forwarded through `vega-compose`'s `VegaChart`.

  A URL is asked of the resolver **once**, not once per frame, and a refusal is remembered
  too — without which a host that fetches would have been fetching on every frame of every
  pan. `onUnresolvedImage` is told once per URL, matching the Compose Multiplatform chart so
  the same host code works on either renderer; the per-frame diagnostic is unchanged, since
  it describes the frame that was drawn. (#99)

- **Every host can be told where its chart was drawn.** `onPlaced` reports the fit scale
  and the offset from the surface's top-left corner, as a `ScenePlacement`, for a host putting
  its own overlay on a chart or turning a point of its own into scene coordinates. The Compose Multiplatform
  and SwiftUI charts have had it since they existed; `VegaChartView` and `vega-compose`
  could not, because `ChartPlacement` was declared in `vega-compose-multiplatform` and a
  `View` cannot depend on a Compose module. `VegaChartView.placement()` is public too, for
  a host that would rather ask than be told.

- **A host can hand the Apple renderer its own font**, through `resolveFont` on
  `ChartSession`, `VegaChartView` and `CoreTextTextEngine`. Both Kotlin renderers have taken
  a resolver for this since before 0.2.0; the Apple side resolved a family name through
  CoreText alone, so an app bundling a face — which most design systems do — could only reach
  a chart by registering it process-wide with `CTFontManagerRegisterGraphicsFont` and hoping
  the name matched. That works and is the wrong shape: process-wide state to configure one
  chart, invisible at the call site, and one specification drawing in different faces on
  different platforms.

  The resolver is consulted for a **named** family and not for a generic one — `sans-serif`
  asks for the reader's default, and answering it would reintroduce the difference this
  removes. It returns a *face* at any size; the chart's own size, weight and slant are
  applied to it. `VegaChartView` defaults to the session's resolver rather than asking for
  the closure twice, because the layout was measured with it: painting a face the boxes were
  not measured for puts every label off its baseline. (#106)

### Fixed

- **The README no longer teaches the Vega-Lite fallback that 0.2.0 removed**, and the
  demo no longer performs it. `converted.vegaJson ?: text` hands a document Vega-Lite
  could not compile to a parser that only understands Vega, which answers with
  complaints phrased in the wrong grammar and buries the one diagnostic that says what
  happened. That is the defect fixed in `ChartSession` for 0.2.0 (#61) — and the
  repository went on documenting it in `README.md` and doing it in both of the demo's
  conversion paths, so a Kotlin host following either reintroduced it. The example now
  branches on a null `vegaJson` and surfaces `converted.diagnostics`; the demo's paste
  screen reports the refusal through a new `PasteReport.refused` without asking the
  runtime, and its bundled-asset path stops the same way. A sentence now says what the
  nullability actually means, since a null `vegaJson` and a `wasVegaLite` of false look
  identical at the call site and only one of them is safe to pass on. Pinned by
  `VegaJsonFallbackTest`, which scans the main sources, the Swift sources and the
  README. (#101)

- **A facet header follows the reader's language whether or not the field was bucketed.**
  `Facet.headerText` threaded the locale for a field carrying a `timeUnit` and wrote
  upstream's `%b %d, %Y` outright for one that did not, three lines apart — so a grid
  split by a bucketed field was captioned in the reader's language and a grid split by a
  plain temporal field was captioned in American English. Both branches now read the same
  `year-month-date` entry, so a bucketed date and an unbucketed one cannot be captioned
  differently. `VegaLocale.EnglishUS` is byte-for-byte unchanged, which is what leaves the
  283 fixture comparisons still. (#98)

- **A date's suffix marker is no longer dropped with the field after it.** A language that
  writes a marker after each number — `%Y年%m月%d日` — derived its year-month form as
  `%Y年%m`, losing the `月`, so a bucketed axis read "2026年08". Dropping a field takes one
  adjacent separator with it, and which one depends on what the separator is for: text
  standing *between* two fields goes with the dropped one, and a marker belonging to the
  field before it stays. The two are told apart by whether the separator carries a letter
  and is attached with no space in front — which keeps `%b %d, %Y` giving `%b %Y`, keeps
  `%d-%m-%Y` giving `%d-%m`, and keeps Spanish `%e de %B de %Y` giving `%e de %B`, none of
  which move. No bundled locale is written with markers, so this only ever affected a
  host-supplied one.

### Internal

Not a change to the engine, and listed because it is a change to what a review can catch.

- **The Swift package's own API is snapshotted**, in `swift/AsterVegaRender/swift-api.txt`,
  from the symbol graph the compiler emits. `foreign-api.txt` covers what Kotlin exports to
  Obj-C; `VegaChartView.init` and `ChartSession` are Swift source and were in no snapshot at
  all, leaving them to `CallShapeTests` — which pins the shapes somebody thought to write
  down, and missed a rebound trailing closure and a missing font seam. Run by
  `scripts/swift-test.sh`, so `check.sh` covers it.

## 0.2.0

### Fixed

- **The Swift package builds on macOS again.** 0.1.0 declared
  `platforms: [.macOS(.v13), .iOS(.v16)]` and shipped an XCFramework carrying the
  two iOS slices and nothing else, so a consumer running `swift build` on a Mac —
  a plain command-line build, an Xcode preview, a package-scheme check — got `no
  such module 'AsterVega'`. iOS itself was unaffected: both slices were there, and
  an iOS Simulator build of the published package succeeds. The release XCFramework
  now carries all three slices; the debug one stays iOS-only, so
  `scripts/ios-demo.sh` keeps its fast path — the exclusion was written for that
  speed and was applied to what ships as well, which is the whole of the defect.
  The release workflow now asserts the slice list against the platforms the
  manifest promises before it tags, because nothing in the build compared the two:
  the artefact was correct by iOS's standards and wrong by the manifest's, and only
  a consumer found out. (#56)

- **A SwiftUI chart with no session installs no gestures**, and one with a session
  says which. Every handler already returned early without a session, but
  `DragGesture(minimumDistance: 0)` claimed the drag on touch-down anyway — so a
  chart in a horizontal scroll view inside a scrolling page stopped both from
  scrolling, where the same host code on Compose scrolled both ways. The button
  trait and `accessibilityRespondsToUserInteraction` are now gated on the same
  condition as the action they advertise, so VoiceOver no longer offers an
  activation that does nothing. And the tap is a `SpatialTapGesture` separate from
  the pan, so `VegaChartView(gestures: .withoutDrag)` keeps taps, hover and
  tooltips without claiming a touch. (#72)

- **The Apple renderer no longer paints a label the axis deliberately hid.** An
  overlapping axis label is hidden at zero opacity rather than removed, and the
  Swift walk guarded on `visible` alone — so the node reached the text branch,
  `brush` answered nil, and `CoreTextDrawing` read that as a paint it could not
  express and drew black. Measured on `label-overlap.vg.json`: 43 labels, 24
  hidden, 43 drawn where the Compose renderer drew 19. The Compose walk's
  zero-opacity guard is now mirrored here, so every mark type is covered and the
  two walks are back in step; the text branch also declines a run with no paint at
  all, and a nil brush is no longer painted. (#71)

- **A Vega-Lite document that will not compile is reported, not reinterpreted as
  Vega.** `ChartSession` fell back to the unconverted text, which a parser that
  only understands Vega then complained about in the wrong grammar's terms —
  measured on a refused construct, three diagnostics about `data`, a missing
  size and nothing to draw, a 0×0 scene published as the chart, and `failure`
  nil. The conversion's own diagnostics are now the chart's, `failure` says why,
  and the chart on screen is left alone. Text that is not Vega-Lite still reaches
  the Vega parser untouched. (#61)

- **A resize only recompiles a chart that asked for one, and no longer on the
  calling thread.** `VegaChartController.containerSize` recompiled
  unconditionally, so a host reporting its layout size on every resize paid a
  full compile per step of a drag for every chart on the page — including every
  chart that states its own width and height. It now skips the compile when the
  loaded document never reads `containerSize()`, and `setContainerSizeAsync` does
  the same work off the calling thread. (#59)
- **`ChartSession.settle()` waits for everything queued, not only the compile.**
  Work `serialised` deferred was started as a task nobody held, so a caller that
  set `containerSize` during a compile and then settled returned before the resize
  had run. The queue is a chain now and `settle()` loops until it is empty. The
  compile is queued with everything else, closing a narrower hazard where a load
  ran beside a deferred touch against a controller documented as unsafe for
  concurrent use. **Setting `ChartSession.containerSize` is asynchronous** — await
  `settle()` where the new scene is needed. (#60)

- **The accessibility summary threshold counts data marks, and the guides survive
  it.** It counted every focusable element, so a chart's axes and legend pushed it
  over before the data was dense — measured: 118 points, two axes and a legend is
  121 focusable elements, and the whole tree collapsed at 118 marks. A reader lost
  per-mark exploration of the entire chart rather than of the crowded part, and
  lost the axes and the legend too. The summary now stands in for the marks alone
  and counts only those, and the threshold is a parameter on every host —
  `AccessibilityTree.elements(maxExposedMarks =)`, the Compose and SwiftUI views,
  and the Android view's `accessibilityMaxExposedMarks`. (#65)

- **`legend.labelExpr` is honoured**, as `axis.labelExpr` already was. Upstream
  destructures it out and writes `encode.labels.update.text` from it on both
  guides; this compiler did it for the axis only, so a `legend.labelExpr`
  survived into the emitted Vega and the *Vega* parser reported it as an unknown
  property two stages later, while the labels were drawn from the scale's domain
  at full length. Since the untruncated labels are what the legend's width is
  computed from, a chart over long category names overflowed whatever held it,
  with no host workaround. (#70)

- **One bytecode level per release.** 0.1.0 published its jars at Java 17 and
  `vega-compose-multiplatform`'s Android AAR at Java 21, because the pin named a
  Kotlin target *type* and the AGP Kotlin Multiplatform Android target is not one
  of those — so the AAR took the level of whichever JDK cut the release. A
  Robolectric test on a JDK 17 runtime, in a build that resolves the Android
  variant, died with `UnsupportedClassVersionError` at the first composable it
  reached. The level is now pinned per compile *task*, so no target can escape it,
  and `checkBytecodeLevel` asserts it against the class files themselves rather
  than against the configuration that was wrong. (#68)

- **`tickCount` in its interval form is no longer warned about.** The field was
  read twice — once as a number, which warned `PARSE_UNKNOWN_PROPERTY` for
  `"day"` or `{"interval": "day", "step": 20}`, and then again, correctly, as an
  interval. A chart was laid out exactly as it asked and complained about at the
  same time: one warning per axis, four on a page, all false. The warning now
  fires only where a reading really fails — an interval that is not a calendar
  unit, or one named by a signal, both of which used to fall through to a
  chosen count in silence. (#69)

- **A document that draws nothing says so.** A specification with no marks, no
  axes, no legends and no title now reports `PARSE_NOTHING_TO_DRAW` at INFO.
  `{"width": 100, "height": 50}` used to compile to a usable, empty chart with
  no diagnostic of any kind, so a host reading "no diagnostics" as "there is a
  chart" could not tell an empty placeholder object from one that drew. The
  message lists the document's own top-level keys, which is what makes a
  Vega-Lite specification handed to the Vega parser — previously silent —
  legible: it reads `mark, encoding`. (#57)

### Added

- **A host can supply its own rules for a locale, not just tables.**
  `VegaLocale.rules: VegaFormatRules?` decides what a name-bearing directive says
  and what digits a number is written with — the two things a lookup table
  provably cannot express, being a contextual name (Polish `stycznia` beside a day
  number, `styczeń` alone) and a numbering system, since the engine wrote
  `value.toString()` and that is ASCII always. It is also where a *device's* own
  preferences can get in. **A specification's format decides the shape and the
  rules decide the details inside it**: `"format": "%b %d, %Y"` keeps that order,
  those fields and those widths whatever a host supplies, and literal text the
  document typed is never passed to a rule. Every method may answer null, and
  `EnglishUS` carries no rules, so the differential comparisons are untouched.

- **The two renderers' draw-call sequences are compared against each other.** Both
  `SceneWalk` implementations claim to emit "the same calls in the same order" and
  nothing checked it — which is how the Apple renderer came to paint labels the
  axis had hidden while Compose did not, with both renderers' own tests green.
  `test-fixtures/scene-walk/*.calls.txt` is written from the Compose walk by
  `SceneWalkGoldenTest` and asserted against the Swift walk by
  `SceneWalkParityTests`. It found a second divergence immediately: the Swift
  `DrawTextRun` carried no `letterSpacing`, so a spaced label was **measured**
  with spacing and **drawn** without it. Fixed. (#71)

- **A host is told which image URL could not be resolved**, once per URL:
  `VegaChart(onUnresolvedImage =)` and `VegaChartView(onUnresolvedImage:)`, both
  additive. Making it usable required fixing something else first — only
  successful decodes were cached, so a URL that had already failed was handed back
  to the host's resolver on **every frame**, and a report fired from the draw
  would have fired with it. Refusals are cached now on both renderers, and
  `ImageCache.clear()` / `CoreGraphicsTarget.clearImageCache()` give a host that
  has recovered another go. `ImageCache.unresolvedImages` is the same facts
  without a callback. (#58)

- **A host can register named font families with the Compose renderer**, through
  `namedFontFamily` or `rememberVegaTextEngine(fontFamilies)`. The default
  resolver matched the generic CSS keywords and nothing else, so a themed
  specification naming a real face was drawn in the platform's default one — and
  said nothing about it. The Apple and Android engines resolve a device family by
  name; common Compose code cannot, so only a host holding the `FontFamily` can.
  `ComposeTextEngine.unresolvedFontFamilies` names what went unresolved, a text
  engine having no diagnostics channel of its own. (#66)

- **`VegaChart(sizing = SceneSizing.Fill)`**, so `fit` has something to do. The
  composable appended `Modifier.size(scene.width.dp, scene.height.dp)`
  unconditionally, so a caller that bounded neither dimension got the scene's own
  size whatever `fit` said — for a `width: "container"` chart, about 300 units plus
  axes in however much room was going. `Fill` takes the slot where there is one
  and falls back to the scene's size where there is not. `SceneSizing.Scene`
  remains the default. (#67)

- **An image resolver on both public view APIs.** `DrawScopeTarget` and
  `CoreGraphicsTarget` have each taken one from the start and neither
  `VegaChart` nor `VegaChartView` had a parameter for it, so a chart with a
  remote image mark drew every other mark and a hole where the image would be,
  with no supported way to supply a fetcher. Exposing it also required the
  Compose decode cache to outlive a frame: a target is built per draw, so a
  heatmap's raster was being re-decoded every frame and a host's fetcher would
  have been called every frame. `ImageCache` and `rememberVegaImageCache` are
  the seam; it is bounded and least-recently-used. (#58)

- **A locale decides the order of a date, not only its names.** `%b` always
  resolved to the reader's month abbreviation, but the *pattern* came from tables
  with no locale in them, so a Dutch axis read `mei 21, 2026`. `VegaLocale.date`
  is d3's `%x` and is now derived from, and `time` likewise for the clock — so a
  locale copied out of a d3 locale JSON reads `21 mei 2026` and gets 24-hour ticks
  without being told to. This is a deliberate **divergence from upstream**, whose
  `timeUnitSpecifier` takes no locale: `VegaLocale.EnglishUS` is pinned to
  upstream's own answers and is the locale every differential comparison runs
  under, which `LocaleDefaultsTest` and the upstream vector replay now assert.
  `timeUnitSpecifierOverrides` and `timeTickFormatOverrides` state a table
  outright where derivation is not wanted. The Vega-Lite compiler carries a locale
  for the first time — the pattern is written on that side — so
  `VegaLiteCompiler`, `VegaLiteInput.toVega` and `Config` take one, and
  `ChartSession` passes its own. `VegaLocale.init`, `doCopy`,
  `TimeUnits.specifier` and `toVega` change signature at the Obj-C boundary, and
  `DateField` is new; recorded in `foreign-api.txt`. (#62)

- **A specification that reads `containerSize()` with no host size supplied now
  says so**, per dimension, as `EXPRESSION_CONTAINER_SIZE_UNANSWERED` at INFO.
  The answer is unchanged — `[null, null]` is what a browser gives outside a
  container and what upstream gives headless — but a document branching on a
  breakpoint used to take its "no container" arm with nothing in the diagnostics
  channel to explain the layout. `CompiledSpec.readsContainerSize` publishes the
  same fact, so a host can decide whether a resize is worth a recompile at all;
  it is false for any chart that declares its own width and height.
  `Expression.functionDependencies` is the new seam behind both. (#63)

- **`usermeta` reaches the host**, as `VegaSpec.usermeta` and so as
  `CompiledSpec.spec?.usermeta`, on Kotlin and Swift alike. It was previously
  discarded with one `usermeta is ignored` warning per compile, whatever it
  carried — so the diagnostic was the whole of the feature, and a document
  carrying supplementary data for the host to consume lost it unconditionally.
  Absent is null and `{}` is an empty map; a non-object `usermeta` is reported
  and dropped. Vega-Lite already carried it onto the Vega it emits, so a
  document in either grammar arrives with it intact. `VegaSpec.init` and
  `doCopy` gain a parameter, which is a new Obj-C signature — recorded in
  `foreign-api.txt`. (#64)

## 0.1.0

First release.

### The engine

A port of Vega to Kotlin Multiplatform, verified differentially against upstream
Vega 6.3.1 rather than against its own expectations: 193 fixtures are compiled by
both engines and compared mark by mark, and the d3 and `vega-*` test suites are
replayed from recorded vectors.

Expressions, signals, 49 of upstream's 51 documented data transforms, every scale
type in scope, geographic projections, and an event handler that recompiles the
chart.

### Vega-Lite

A Vega-Lite compiler, compared **property by property** against upstream
Vega-Lite 6.4.3 on 282 fixtures — not only the picture it draws, because
Vega-Lite's value is in the defaults it supplies and each of those is one property
of the output. All **627** of upstream's own gallery examples compile to the
specification upstream compiles them to.

`VegaLiteInput.toVega` accepts either grammar and says which it read, on every
host.

### Renderers

- Android `Canvas`, with accessibility nodes
- Jetpack Compose, and Compose Multiplatform for Android, iOS and the desktop
- CoreGraphics for Apple platforms, in Swift
- SVG, PNG and PDF export

### Targets

`jvm`, `macosArm64`, `iosArm64`, `iosSimulatorArm64`, `linuxX64`, and Android. No
`iosX64`: `ktecma262` 0.2.0 does not publish that slice, so the target cannot
resolve its dependencies. See the platform table in README.md.

### What a host supplies

Everything the engine cannot know is a **constructor parameter beside the text engine**, and each
one is reachable from Kotlin *and* from Swift:

- **`locale`** — every generated string: month names, number separators, the sentences a screen
  reader is given. `VegaCaptions` is an interface rather than a table, because those sentences are
  grammar. Parsing stays English, d3's parsing being part of the wire format.
- **`timeZone`** — which zone *local* means, for a `time` scale's ticks, `timeunit`'s buckets, the
  local expression functions and the zone a timestamp with no offset in the data is read in. Null is
  the device's own. `utc` forms are untouched.
- **`hostConfig`** — a `config` block the app supplies, which the specification's own beats key by
  key: how a chart drawn on a dark surface is legible when the server chose colours for a white page.
- **`containerSize`** — what `width: "container"` asks for, a responsive width having no answer
  inside the specification.
- **`hostData`** — a table the **app** holds rather than the payload: `setData(name, rows)`, which is
  upstream's `view.data`. The rows arrive where inline values would, so `format.parse` and every
  transform run over them unchanged.

### What a host gets back

- A **scene**, and diagnostics rather than exceptions. `DiagnosticSeverity` says what each level means
  for the chart, and README.md states the policy a host should apply to it.
- **Interaction**, on every renderer: tap, long press, pan, pinch, hover and keys, dispatched into the
  specification's own event handlers. Pan and zoom are drawn, not merely accumulated.
- **Accessibility**: one element per mark, axis, legend and title, positioned so a reader can explore
  by touch — as virtual nodes on Android, as positioned elements in SwiftUI, as semantics in Compose.
- **Tooltips** as rows and text in the chart's own locale, with the anchor to put them at. Drawing the
  bubble is the app's, since what a bubble looks like is a design-system decision.
- **Fonts and text size** from the host: a resolver for a bundled face on every renderer, and the
  reader's text-scale setting applied to measurement *and* drawing.

### Consuming it

Maven Central under `io.github.mgilbir.astervega`, one version for every module,
and a Swift package whose `Package.swift` at tag `vX.Y.Z` names the XCFramework of
that same release — the release workflow writes the checksum and then creates the
tag, so one tag serves both ecosystems.

Every published module carries a committed ABI dump under `api/`, for the JVM
surface and for the native one, checked by `scripts/check.sh`.

### Fixed before the first release

- `mark.clip` on a mark that is not a group was read for bounds and never applied
  when drawing, so a value past the scale's domain was painted over the axis
  instead of being hidden.
- A chart's own `name` was used verbatim where it prefixes every scale, axis and
  signal reference; upstream substitutes non-word characters, so `score-total`
  became `score_total` there and this engine disagreed with it.
- An unknown top-level Vega-Lite property was dropped without a diagnostic, and
  `usermeta` — which upstream carries onto the compiled Vega — was one of them.
- A `$schema` naming another major version of Vega-Lite was compiled with version
  6 rules and said nothing about it.
- A **group** was picked anywhere inside its bounds, so a tap on blank space selected
  the frame every compiled chart wraps its marks in and a host reported one selected
  mark with nothing under the finger. Upstream picks a group only where it paints.
  A mark hidden by a clip was tappable for the same reason, and a rounded bar was
  picked in the corners it does not fill.
- **Pan and zoom updated the controller and did not move the chart** on the Compose
  Multiplatform and Swift renderers, so a gesture made "reset" available and appeared
  to do nothing.
- The Compose Multiplatform renderer took **no pointer input at all**: a mark could be
  activated by a screen reader and not by a finger.
- Three compile inputs — the locale, the host configuration and the container width —
  were **unreachable from Swift**, so three implemented features were available on
  Android only.
- The reader's text-size setting was honoured on Android and in Compose and ignored on
  iOS; a font the app ships could not reach a chart on the Android View at all.
- A `Modifier` passed to the Compose Multiplatform chart could not make it any bigger
  than its scene, which made the default fit mean nothing.
- The derived label a screen reader reads spoke a raw epoch number on a time axis, and
  then — briefly — a datum rounded to the axis's tick precision, which is a nicer label
  and a false statement about one measurement.
