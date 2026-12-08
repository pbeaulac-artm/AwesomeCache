//
//  AwesomeCacheTests.swift
//  AwesomeCacheTests
//
//  Created by Alexander Schuch on 31/01/15.
//  Copyright (c) 2015 Alexander Schuch. All rights reserved.
//

import UIKit
import XCTest
@testable import AwesomeCache

class AwesomeCacheTests: XCTestCase {

    func testFileProtectionIsApplied() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("protectedCache-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }

        let cache = try Cache<NSString>(name: "protected", directory: directory, fileProtection: FileProtectionType.none.rawValue)

        cache.setObject("value", forKey: "key")
        XCTAssertEqual(cache.object(forKey: "key"), "value")
    }

    func testIsOnMemory() throws {
        let cache = try Cache<NSString>(name: "testIsOnMemory")
        cache.setObject("value", forKey: "memoryKey")
        XCTAssertTrue(cache.isOnMemory(forKey: "memoryKey"))

        cache.cache.removeAllObjects()
        XCTAssertFalse(cache.isOnMemory(forKey: "memoryKey"))
    }

    func testWriteFailureKeepsObjectInMemoryOnly() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("writeFailure-\(UUID().uuidString)")
        let cache = try Cache<NSString>(name: "writeFailure", directory: directory)
        try FileManager.default.removeItem(at: directory)

        cache.setObject("value", forKey: "key")
        XCTAssertEqual(cache.object(forKey: "key"), "value")

        cache.cache.removeAllObjects()
        XCTAssertNil(cache.object(forKey: "key"))
    }

    func testCacheCanBeSharedAcrossTasks() async throws {
        let cache = try Cache<NSString>(name: "testSendable")

        await Task.detached {
            cache.setObject("value", forKey: "key")
        }.value

        XCTAssertEqual(cache.object(forKey: "key"), "value")
    }

    func testCacheObjectInitFailsWhenKeysAreMissing() {
        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        archiver.finishEncoding()
        let unarchiver = try! NSKeyedUnarchiver(forReadingFrom: archiver.encodedData)
        unarchiver.requiresSecureCoding = false

        XCTAssertNil(CacheObject(coder: unarchiver))
    }

    func testCustomCachePath() {
        let url = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        let cache = try! Cache<NSString>(name: "CustomCachePath", directory: url)

        cache.setObject("AddedString", forKey: "add")
        XCTAssertNotNil(cache.object(forKey: "add"), "Added object should not be nil")
    }

    func testGetterAndSetter() {
        let cache = try! Cache<NSString>(name: "testGetterAndSetter")

        let nilObject = cache.object(forKey: "unavailable")
        XCTAssertNil(nilObject, "Getting an unavailable object should return nil")

        cache.setObject("AddedString", forKey: "add")
        XCTAssertNotNil(cache.object(forKey: "add"), "Added object should not be nil")
        XCTAssertEqual("AddedString", cache.object(forKey: "add")!, "Fetched object should be equal to the inserted object")
    }

    func testGetExpiredObjectIfPresent() {
        let cache = try! Cache<NSString>(name: "testGetExpiredObject")

        cache.setObject("AlreadyExpired", forKey: "alreadyExpired", expires: .date(Date().addingTimeInterval(-1)))

        XCTAssertNotNil(cache.object(forKey: "alreadyExpired", returnExpiredObjectIfPresent: true), "Already expired object should be returned when `returnExpiredObjectIfPresent` is true")
        XCTAssertNil(cache.object(forKey: "alreadyExpired"), "Already expired object should not be returned when `returnExpiredObjectIfPresent` is not set")
    }

    func testRemoveObject() {
        let cache = try! Cache<NSString>(name: "testRemoveObject")

        cache.setObject("AddedString", forKey: "remove")
        XCTAssertNotNil(cache.object(forKey: "remove"), "Added object should not be nil")
        XCTAssertEqual("AddedString", cache.object(forKey: "remove")!, "Fetched object should be equal to the inserted object")

        cache.removeObject(forKey: "remove")
        XCTAssertNil(cache.object(forKey: "remove"), "Removed object should be nil")
    }

    func testRemoveAllObjects() {
        let cache = try! Cache<NSString>(name: "testRemoveAllObjects")

        cache.setObject("AddedString 1", forKey: "remove 1")
        cache.setObject("AddedString 2", forKey: "remove 2")
        XCTAssertNotNil(cache.object(forKey: "remove 1"), "Added object should not be nil")
        XCTAssertNotNil(cache.object(forKey: "remove 2"), "Added object should not be nil")

        cache.removeAllObjects()
        XCTAssertNil(cache.object(forKey: "remove 1"), "Removed object should be nil")
        XCTAssertNil(cache.object(forKey: "remove 2"), "Removed object should be nil")
    }

    func testRemoveExpiredObjects() {
        let cache = try! Cache<NSString>(name: "testRemoveExpiredObjects")

        cache.setObject("NeverExpires", forKey: "never", expires: .never)
        cache.setObject("ExpiresIn2Seconds", forKey: "2Seconds", expires: .seconds(2))
        cache.removeExpiredObjects()

        XCTAssertNotNil(cache.object(forKey: "never"), "Added object should not be nil since it never expires")
        XCTAssertNotNil(cache.object(forKey: "2Seconds"), "Added object should not be nil since 2 seconds have not passed")

        sleep(3)

        cache.removeExpiredObjects()
        XCTAssertNotNil(cache.object(forKey: "never"), "Object should not be nil since it never expires")
        XCTAssertNil(cache.object(forKey: "2Seconds"), "Object should be nil since 2 seconds have passed")
    }

    func testSubscripting() {
        let cache = try! Cache<NSString>(name: "testSubscripting")

        cache["addSubscript"] = "AddedString"
        XCTAssertNotNil(cache["addSubscript"], "Get non-nil object via subscript")
        XCTAssertEqual("AddedString", cache["addSubscript"]!, "Get non-nil object via subscript")

        cache["addSubscript"] = nil
        XCTAssertNil(cache["addSubscript"], "Get deleted object via subscript")
    }

    func testInvalidKey() {
        let cache = try! Cache<NSString>(name: "testInvalidKey")

        let key = "//$%foobar--893"
        cache.setObject("AddedString", forKey: key)
        XCTAssertNotNil(cache.object(forKey: key), "Added object should not be nil")
        XCTAssertEqual("AddedString", cache.object(forKey: key)!, "Fetched object should be equal to the inserted object")
    }

    func testObjectExpiry() {
        let cache = try! Cache<NSString>(name: "testObjectExpiry")

        cache.setObject("NeverExpires", forKey: "never", expires: .never)
        cache.setObject("ExpiresIn2Seconds", forKey: "2Seconds", expires: .seconds(2))
        cache.setObject("ExpiresAtDate", forKey: "atDate", expires: .date(Date().addingTimeInterval(4)))

        XCTAssertNotNil(cache.object(forKey: "never"), "Never expires")
        XCTAssertNotNil(cache.object(forKey: "2Seconds"), "Expires in 2 seconds")
        XCTAssertNotNil(cache.object(forKey: "atDate"), "Expires in 4 seconds")

        sleep(2)

        XCTAssertNotNil(cache.object(forKey: "never"), "Never expires")
        XCTAssertNil(cache.object(forKey: "2Seconds"), "Expires in 2 seconds")
        XCTAssertNotNil(cache.object(forKey: "atDate"), "Expires in 4 seconds")

        sleep(2)

        XCTAssertNotNil(cache.object(forKey: "never"), "Never expires")
        XCTAssertNil(cache.object(forKey: "2Seconds"), "Expires in 2 seconds")
        XCTAssertNil(cache.object(forKey: "atDate"), "Expires in 3 seconds")
    }

    func testAllObjects() {
        let cache = try! Cache<NSString>(name: "testAllObjects")

        cache.setObject("NeverExpires", forKey: "never", expires: .never)
        cache.setObject("ExpiresIn2Seconds", forKey: "2Seconds", expires: .seconds(2))
        cache.setObject("ExpiresAtDate", forKey: "atDate", expires: .date(Date().addingTimeInterval(4)))

        sleep(2)

        let all = cache.allObjects()

        XCTAssertTrue(all.count == 2, "2 returned objects")
        XCTAssertTrue(all.contains("NeverExpires"), "Never expires")
        XCTAssertFalse(all.contains("ExpiresIn2Seconds"), "Expires in 2 seconds")
        XCTAssertTrue(all.contains("ExpiresAtDate"), "Expires in 4 seconds")

        let expiredIncluded = cache.allObjects(includeExpired: true)
        XCTAssertTrue(expiredIncluded.count == 3, "3 returned objects")
        XCTAssertTrue(expiredIncluded.contains("NeverExpires"), "Never expires")
        XCTAssertTrue(expiredIncluded.contains("ExpiresIn2Seconds"), "Expires in 2 seconds")
        XCTAssertTrue(expiredIncluded.contains("ExpiresAtDate"), "Expires in 4 seconds")
    }

    func testRemoveAllExpiredObjects() {
        let cache = try! Cache<NSString>(name: "testRemoveAllExpiredObjects")

        cache.setObject("NeverExpires", forKey: "never", expires: .never)
        cache.setObject("AlreadyExpired", forKey: "alreadyExpired", expires: .date(Date().addingTimeInterval(-1)))

        cache.cache.removeAllObjects() // Prevent the in-memory cache to return the object when trying to read the expiration date
        cache.removeExpiredObjects()

        XCTAssertNotNil(cache.object(forKey: "never"), "Never expires")
        XCTAssertNil(cache.object(forKey: "alreadyExpired"), "Already expired")
    }

    func testCacheBlockExecuted() {
        let cache = try! Cache<NSString>(name: "testCacheBlockExecuted")
        var executed = false

        cache.setObject(forKey: "blockExecuted", cacheBlock: { successBlock, failureBlock in
            executed = true
            successBlock("AddedString", .never)
        }, completion: { object, isLoadedFromCache, error in
            XCTAssertNotNil(object, "Cached object not nil")
            XCTAssertEqual("AddedString", object!, "Get cached object")

            XCTAssertNotNil(cache.object(forKey: "blockExecuted"), "Get cached object")
            XCTAssertTrue(executed, "Block was executed")
            XCTAssertFalse(isLoadedFromCache, "Object was not loaded cached")
            XCTAssertNil(error, "Error is nil")
        })

        // Make sure to always drain the cache
        cache.removeAllObjects()
    }

    func testCacheBlockNotExecuted() {
        let cache = try! Cache<NSString>(name: "testCacheBlockNotExecuted")
        var executed = false

        cache.setObject("AddedString", forKey: "blockNotExecuted")

        cache.setObject(forKey: "blockNotExecuted", cacheBlock: { successBlock, failureBlock in
            executed = true
            successBlock("SometingElse", .never)
        }, completion: { object, isLoadedFromCache, error in
            XCTAssertNotNil(object, "Cached object not nil")
            XCTAssertEqual("AddedString", object!, "Get cached object")

            XCTAssertNotNil(cache.object(forKey: "blockNotExecuted"), "Get cached object")
            XCTAssertEqual("AddedString", cache.object(forKey: "blockNotExecuted")!, "Get cached object")

            XCTAssertFalse(executed, "Block was not executed")
            XCTAssertTrue(isLoadedFromCache, "Object was loaded from cached")
            XCTAssertNil(error, "Error is nil")
        })
    }

    func testCacheBlockError() {
        let cache = try! Cache<NSString>(name: "testCacheBlockError")

        cache.setObject(forKey: "blockError", cacheBlock: { successBlock, failureBlock in
            let error = NSError(domain: "AwesomeCacheErrorDomain", code: 42, userInfo: nil)
            failureBlock(error)
        }, completion: { object, isLoadedFromCache, error in
            XCTAssertNil(object, "Cached object nil")
            XCTAssertNil(cache.object(forKey: "blockError"), "Get cached object")

            XCTAssertFalse(isLoadedFromCache, "Object was loaded from cached")
            XCTAssertNotNil(error, "Error is nil")
            XCTAssert(error!.domain == "AwesomeCacheErrorDomain", "Error domain")
            XCTAssert(error!.code == 42, "Error code")
        })
    }

    func testDiskPersistance() {
        let cache = try! Cache<NSString>(name: "testDiskPersistance")

        cache.setObject("foobar", forKey: "persistedObject")
        let beforeObject = cache.object(forKey: "persistedObject")
        XCTAssertNotNil(beforeObject)

        // Remove all objects from internal NSCache
        // to force reload from disk
        cache.cache.removeAllObjects()

        let afterObject = cache.object(forKey: "persistedObject")
        XCTAssertNotNil(afterObject)
    }

    /// Cache file generated with the previous (CocoaPods / Swift 3) version of AwesomeCache
    func testReadsLegacyCacheFile() throws {
        let legacyFile = "YnBsaXN0MDDUAQIDBAUGBwpYJHZlcnNpb25ZJGFyY2hpdmVyVCR0b3BYJG9iamVjdHMSAAGGoF8QD05TS2V5ZWRBcmNoaXZlctEICVRyb290gAGmCwwTFBgeVSRudWxs0w0ODxARElV2YWx1ZVpleHBpcnlEYXRlViRjbGFzc4ACgAOABVtsZWdhY3lWYWx1ZdIVDxYXV05TLnRpbWUjQi1jw38AAACABNIZGhscWiRjbGFzc25hbWVYJGNsYXNzZXNWTlNEYXRlohsdWE5TT2JqZWN00hkaHyBfEBhBd2Vzb21lQ2FjaGUuQ2FjaGVPYmplY3SiIR1fEBhBd2Vzb21lQ2FjaGUuQ2FjaGVPYmplY3QACAARABoAJAApADIANwBJAEwAUQBTAFoAYABnAG0AeAB/AIEAgwCFAJEAlgCeAKcAqQCuALkAwgDJAMwA1QDaAPUA+AAAAAAAAAIBAAAAAAAAACIAAAAAAAAAAAAAAAAAAAET"
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("legacyCache-\(UUID().uuidString)")
        let cache = try Cache<NSString>(name: "legacy", directory: directory)
        defer { try? FileManager.default.removeItem(at: directory) }

        let data = try XCTUnwrap(Data(base64Encoded: legacyFile))
        try data.write(to: directory.appendingPathComponent("legacyKey.cache"))

        XCTAssertEqual(cache.object(forKey: "legacyKey"), "legacyValue")
    }

    func testCorruptedCacheFileReturnsNil() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("corruptedCache-\(UUID().uuidString)")
        let cache = try Cache<NSString>(name: "corrupted", directory: directory)
        defer { try? FileManager.default.removeItem(at: directory) }

        try Data("not an archive".utf8).write(to: directory.appendingPathComponent("badKey.cache"))

        XCTAssertNil(cache.object(forKey: "badKey"))
    }

    func testTruncatedAndUnknownClassFilesReturnNil() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("brokenCache-\(UUID().uuidString)")
        let cache = try Cache<NSString>(name: "broken", directory: directory)
        defer { try? FileManager.default.removeItem(at: directory) }

        let valid = try NSKeyedArchiver.archivedData(withRootObject: CacheObject(value: "x" as NSString, expiryDate: Date.distantFuture), requiringSecureCoding: false)
        try valid.prefix(valid.count / 2).write(to: directory.appendingPathComponent("truncated.cache"))
        try Data().write(to: directory.appendingPathComponent("empty.cache"))

        // Same archive, but referencing a class that does not exist
        let plist = try XCTUnwrap(PropertyListSerialization.propertyList(from: valid, format: nil) as? [String: Any])
        var objects = try XCTUnwrap(plist["$objects"] as? [Any])
        for (index, object) in objects.enumerated() {
            if var dict = object as? [String: Any], dict["$classname"] != nil {
                dict["$classname"] = "Missing.Class"
                dict["$classes"] = ["Missing.Class", "NSObject"]
                objects[index] = dict
            }
        }
        var broken = plist
        broken["$objects"] = objects
        let unknown = try PropertyListSerialization.data(fromPropertyList: broken, format: .binary, options: 0)
        try unknown.write(to: directory.appendingPathComponent("unknown.cache"))

        XCTAssertNil(cache.object(forKey: "truncated"))
        XCTAssertNil(cache.object(forKey: "empty"))
        XCTAssertNil(cache.object(forKey: "unknown"))
    }

}
