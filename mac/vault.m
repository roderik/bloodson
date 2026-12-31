// Keeps the sign-ins of music services in the login keychain, as one entry that Keychain Access shows.
#import <Foundation/Foundation.h>
#import <Security/Security.h>

static NSMutableDictionary *entry(void) {
    return [@{ (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword, (__bridge id)kSecAttrService: @"Bloodson",
               (__bridge id)kSecAttrAccount: @"Music services" } mutableCopy];
}

uint32_t bloodson_vault_keep(const uint8_t *file, uint64_t fn, const uint8_t *secret, uint64_t n) {
    (void)file; (void)fn;
    @autoreleasepool {
        if (n == 0) {
            OSStatus gone = SecItemDelete((__bridge CFDictionaryRef)entry());
            return gone == errSecSuccess || gone == errSecItemNotFound;
        }
        NSData *data = [NSData dataWithBytes:secret length:n];
        OSStatus r = SecItemUpdate((__bridge CFDictionaryRef)entry(), (__bridge CFDictionaryRef)@{ (__bridge id)kSecValueData: data });
        if (r == errSecItemNotFound) {
            NSMutableDictionary *fresh = entry();
            fresh[(__bridge id)kSecValueData] = data;
            fresh[(__bridge id)kSecAttrLabel] = @"Bloodson music services";
            r = SecItemAdd((__bridge CFDictionaryRef)fresh, NULL);
        }
        return r == errSecSuccess;
    }
}

uint64_t bloodson_vault_read(const uint8_t *file, uint64_t fn, uint8_t *out, uint64_t room) {
    (void)file; (void)fn;
    @autoreleasepool {
        NSMutableDictionary *ask = entry();
        ask[(__bridge id)kSecReturnData] = @YES;
        CFTypeRef found = NULL;
        OSStatus r = SecItemCopyMatching((__bridge CFDictionaryRef)ask, &found);
        if (r == errSecItemNotFound) return 0;
        if (r != errSecSuccess || !found) return UINT64_MAX;
        NSData *data = CFBridgingRelease(found);
        if (data.length > room) return UINT64_MAX;
        memcpy(out, data.bytes, data.length);
        return data.length;
    }
}
