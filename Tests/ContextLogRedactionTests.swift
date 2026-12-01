/*
 * This file is part of the Scandit Data Capture SDK
 *
 * Copyright (C) 2026- Scandit AG. All rights reserved.
 */

import XCTest

@testable import ScanditFrameworksCore

final class ContextLogRedactionTests: XCTestCase {
    func testContextArgumentsPreserveValidFieldsAndSizeCap() throws {
        let fields = LogRedaction.redactFields(
            message: "updateContextFromJson",
            fields: [
                "args": [
                    "contextJson": #"{"licenseKey":"sample","ok":"keep"}"#,
                    "nested": ["contextJson": String(repeating: "x", count: 8193)],
                    "note": "free text",
                ]
            ]
        )
        let args = try XCTUnwrap(fields?["args"] as? [String: Any])
        let text = try XCTUnwrap(args["contextJson"] as? String)
        let context = try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: String]
        XCTAssertEqual(context?["licenseKey"], "[redacted]")
        XCTAssertEqual(context?["ok"], "keep")
        XCTAssertEqual((args["nested"] as? [String: String])?["contextJson"], "[omitted: 8193 chars]")
        XCTAssertEqual(args["note"] as? String, "free text")
    }

    func testOpaqueContextIsRepresentedByItsLength() {
        let fields = LogRedaction.redactFields(
            message: "createContextFromJson",
            fields: ["args": ["contextJson": "sample"]]
        )
        let args = fields?["args"] as? [String: Any]
        XCTAssertEqual(args?["contextJson"] as? String, "[omitted: 6 chars]")
    }

    func testDirectContextFailureLogsOnlyErrorTypeAndFixedDescription() {
        let cause = NSError(domain: "test", code: 1, userInfo: [NSLocalizedDescriptionKey: "sample-marker"])
        var messages: [String] = []
        CoreModule.rejectContextDeserialization(cause, result: FakeFrameworksResult()) { prefix, error in
            messages.append("\(prefix) \(error.localizedDescription)")
        }
        XCTAssertEqual(messages, ["Context failure (NSError): Unable to deserialize the data capture context."])
    }

    func testOpaqueArgumentOfUnrelatedCommandIsPreserved() {
        let fields = LogRedaction.redactFields(message: "other", fields: ["args": ["contextJson": "sample"]])
        let args = fields?["args"] as? [String: Any]
        XCTAssertEqual(args?["contextJson"] as? String, "sample")
    }
}
