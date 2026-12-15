import XCTest
import AsterVega

/// ktecma262's regular expressions, from Swift, through the `AsterVega` framework (#624).
///
/// The engine was already linked into the framework as the expression language's dependency, and
/// `RegExp` already crossed as `Ktecma262RegExp` because `VegaValue.Pattern` names it — by accident,
/// without its error types, and unsafe to call: nothing was `@Throws`. A host that validates user
/// input wants the same answer as the browser, the Android build and the server, and this is the
/// engine that gives it.
///
/// Two things are asserted besides "it compiles". **Errors arrive as Swift `throw`s**: before
/// ktecma262 0.4.0 marked them `@Throws`, a syntax error reaching Swift terminated the process, and that
/// is the reason the export waited for that release. **Positions are JavaScript's**: UTF-16 offsets,
/// which is what `NSString` counts in and what `String.count` does not.
final class RegExpTests: XCTestCase {

  private func compile(_ source: String, _ flags: String = "u") throws -> RegExp {
    try RegExp.Companion.shared.compile(source: source, flags: flags)
  }

  func testCompilesWithFlagsAndTests() throws {
    let regexp = try compile("^[\\p{L}][\\p{L}\\p{N}_]*$")
    XCTAssertTrue(regexp.unicode)
    XCTAssertEqual(regexp.source, "^[\\p{L}][\\p{L}\\p{N}_]*$")
    XCTAssertTrue(try regexp.test(input: "café_2"))
    XCTAssertFalse(try regexp.test(input: "2café"))
  }

  /// `index` is a UTF-16 offset. The emoji before the match is one Swift `Character` and two code
  /// units, so an implementation that counted characters would answer 2.
  func testExecReportsUtf16OffsetsAndGroups() throws {
    let regexp = try compile("(?<word>b+)")
    let match = try XCTUnwrap(try regexp.exec(input: "a😀bbc"))
    XCTAssertEqual(match.index, 3)
    XCTAssertEqual(match.value, "bb")
    XCTAssertEqual(match.get(name: "word"), "bb")
    XCTAssertNil(try regexp.exec(input: "xyz"))
  }

  /// `matchesEntirely` is the whole-value check a validator wants. `/a|ab/` against `"ab"` is the
  /// case both shortcuts get wrong: `exec` finds `"a"`, and a span check on that rejects a value the
  /// pattern accepts.
  func testMatchesEntirely() throws {
    let regexp = try compile("a|ab")
    XCTAssertTrue(try regexp.matchesEntirely(input: "ab"))
    XCTAssertFalse(try regexp.matchesEntirely(input: "abc"))
    XCTAssertEqual(try regexp.exec(input: "ab")?.value, "a")
  }

  /// A syntax error is a Swift error carrying the Kotlin exception, and so its position. It used to
  /// terminate the process.
  func testSyntaxErrorThrows() {
    // The stray `)` is at UTF-16 offset 4: the emoji before it is two code units.
    XCTAssertThrowsError(try compile("😀ab)")) { error in
      let thrown = (error as NSError).userInfo["KotlinException"]
      let syntax = thrown as? RegExpSyntaxError
      XCTAssertNotNil(syntax, "expected a RegExpSyntaxError, got \(String(describing: thrown))")
      XCTAssertEqual(syntax?.position, 4)
    }
    // `u` is what makes a lone `{` an error, as in a browser; without it, Annex B reads it literally.
    XCTAssertThrowsError(try compile("{", "u"))
    XCTAssertNoThrow(try compile("{", ""))
    XCTAssertNil(RegExp.Companion.shared.compileOrNull(source: "(", flags: "u"))
  }

  /// Catastrophic backtracking stops at the step limit and throws, rather than hanging the caller.
  func testStepLimitThrows() throws {
    let regexp = try compile("^(a+)+$")
    regexp.maxSteps = 10_000
    let input = String(repeating: "a", count: 40) + "b"
    XCTAssertThrowsError(try regexp.test(input: input)) { error in
      let thrown = (error as NSError).userInfo["KotlinException"]
      XCTAssertTrue(thrown is RegExpStepLimitError, "got \(String(describing: thrown))")
    }
  }
}
