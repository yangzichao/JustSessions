import JustSessionsAppearance
import Testing

@testable import JustSessions

struct ProviderBrandTests {
    @Test(arguments: ConversationProvider.allCases)
    func theNameSentToThePhoneFindsTheSameBrand(provider: ConversationProvider) {
        #expect(ProviderBrand(rawValue: provider.rawValue) == provider.brand)
    }
}
