//
//  EditSessionSaveAsNewProfileTests.swift
//  ModernTests
//
//  Edit Session's “Save Current Settings as New Profile”: it adds a profile that has the
//  session's settings and changes no existing profile.
//

import XCTest
@testable import iTerm2SharedARC

final class EditSessionSaveAsNewProfileTests: XCTestCase {
    private var addedGuids = [String]()

    override func tearDown() {
        for guid in addedGuids {
            ProfileModel.sharedInstance().removeProfile(withGuid: guid)
        }
        addedGuids = []
        super.tearDown()
    }

    /// A shared profile with a name no other test or profile uses.
    private func addSharedProfile() throws -> [AnyHashable: Any] {
        var profile = ProfileModel.sharedInstance().defaultBookmark() ?? [:]
        let guid = try XCTUnwrap(ProfileModel.freshGuid())
        profile[KEY_GUID] = guid
        profile[KEY_NAME] = "SaveAsNew \(guid)"
        profile[KEY_DEFAULT_BOOKMARK] = "No"
        profile[KEY_SHORTCUT] = "S"
        profile[KEY_BADGE_FORMAT] = "shared"
        ProfileModel.sharedInstance().addBookmark(profile)
        addedGuids.append(guid)
        return profile
    }

    /// A session's copy of a shared profile, with a setting changed in the session.
    private func sessionProfile(from shared: [AnyHashable: Any]) -> [AnyHashable: Any] {
        var session = shared
        session[KEY_ORIGINAL_GUID] = shared[KEY_GUID]
        session[KEY_GUID] = "session-\(shared[KEY_GUID] as? String ?? "")"
        session[KEY_BADGE_FORMAT] = "changed in session"
        session[KEY_SESSION_HOTKEY] = ["keyCode": 1]
        return session
    }

    func testAddsProfileWithSessionSettingsAndLeavesOriginalAlone() throws {
        let shared = try addSharedProfile()
        let sharedGuid = try XCTUnwrap(shared[KEY_GUID] as? String)
        let sharedName = try XCTUnwrap(shared[KEY_NAME] as? String)

        let newGuid = try XCTUnwrap(EditSessionProfileActions.saveAsNewProfile(sessionProfile: sessionProfile(from: shared)))
        addedGuids.append(newGuid)

        let added = try XCTUnwrap(ProfileModel.sharedInstance().bookmark(withGuid: newGuid))
        XCTAssertNotEqual(newGuid, sharedGuid)
        XCTAssertEqual(added[KEY_NAME] as? String, "Copy of \(sharedName)")
        XCTAssertEqual(added[KEY_BADGE_FORMAT] as? String, "changed in session")
        // What belongs to the session, or would clash with the original, is left out.
        XCTAssertNil(added[KEY_ORIGINAL_GUID])
        XCTAssertNil(added[KEY_SESSION_HOTKEY])
        XCTAssertEqual(added[KEY_SHORTCUT] as? String, "")
        XCTAssertEqual(added[KEY_DEFAULT_BOOKMARK] as? String, "No")

        let original = try XCTUnwrap(ProfileModel.sharedInstance().bookmark(withGuid: sharedGuid))
        XCTAssertEqual(original[KEY_BADGE_FORMAT] as? String, "shared")
        XCTAssertEqual(original[KEY_NAME] as? String, sharedName)
        XCTAssertEqual(original[KEY_SHORTCUT] as? String, "S")
    }

    func testSecondSaveGetsANumberedName() throws {
        let shared = try addSharedProfile()
        let sharedName = try XCTUnwrap(shared[KEY_NAME] as? String)
        let session = sessionProfile(from: shared)

        let first = try XCTUnwrap(EditSessionProfileActions.saveAsNewProfile(sessionProfile: session))
        addedGuids.append(first)
        let second = try XCTUnwrap(EditSessionProfileActions.saveAsNewProfile(sessionProfile: session))
        addedGuids.append(second)

        XCTAssertNotEqual(first, second)
        let secondProfile = try XCTUnwrap(ProfileModel.sharedInstance().bookmark(withGuid: second))
        XCTAssertEqual(secondProfile[KEY_NAME] as? String, "Copy of \(sharedName) (2)")
    }
}
