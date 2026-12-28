import Foundation

enum Config {
    static let apiBase = "https://idkstore.idkiq.workers.dev"
    static let signerBase = "http://fr-node-50.katabump.fr:20070"
    static let updateGateURL = URL(string: "https://raw.githubusercontent.com/albyatysjad74-art/ik/main/na.json")!

    static let defaultBanner = "https://i.postimg.cc/jqGkQrdD/C9C8D46A-3CDD-4E4D-8169-21A60D49875C.jpg"
    static let devBadge = "https://i.postimg.cc/ZqVz4DTk/DA3CA0C4-1635-458B-B10B-5A17FD709F51.jpg"

    static let developerName = "dev idk"
    static let developerTelegram = "@x_arw"
    static let developerTelegramURL = URL(string: "https://t.me/x_arw")!

    static let sources: [String] = [
        "https://fastsign.dev/repo.json",
        "https://repository.apptesters.org/apps.json",
        "https://ipastore.pages.dev/private/jom.json",
        "https://ikiraplus.pages.dev/IPA-AR.json",
        "https://file.ipaomtk.com/repo/ipaomtk-repo.json",
        "https://ipa.cypwn.xyz/cypwn.json",
        "https://raw.githubusercontent.com/ufuq-official/ipa/main/repo.json",
        "https://quarksources.github.io/quantumsource.json",
        "https://quarksources.github.io/quantumsource++.json",
        "https://community-apps.sidestore.io/sidecommunity.json",
        "https://quarksources.github.io/altstore-complete.json",
        "https://randomblock1.com/altstore/apps.json",
        "https://provenance-emu.com/apps.json",
        "https://alt.crystall1ne.dev",
        "https://alt.getutm.app",
        "https://altstore.oatmealdome.me",
        "https://theodyssey.dev/altstore/odysseysource.json",
        "https://apps.manicemu.site/altstore",
        "https://github.com/chachillie/Flycast-iOS/raw/main/flycast-ios.json",
        "https://stikdebug.xyz/index.json",
        "https://xitrix.github.io/iTorrent/AltStore.json",
        "https://ish.app/altstore.json",
        "https://taurine.app/altstore/taurinestore.json",
        "https://gbox.run/Public/Source.json",
        "https://bit.ly/wuxuslibrary",
        "https://bit.ly/wuxuslibraryplus",
        "https://raw.githubusercontent.com/vizunchik/AltStoreRus/master/apps.json",
        "https://marketplace.altstore.io",
        "https://github.com/RipeStore/repos/raw/refs/heads/main/RipeStore.json",
        "https://alt.stux.me/repo.json",
        "https://burritosoftware.github.io/altstore/channels/burritosource.json",
        "https://i.cizzuk.net/altstore/source.pal.json"
    ]

    static var profileURL: URL {
        URL(string: "\(apiBase)/api/profile?source=app")!
    }
    static func downloadURL(udid: String) -> URL {
        URL(string: "\(apiBase)/api/download?udid=\(udid)")!
    }
    static func otaURL(ipa: String, bundleId: String, version: String, title: String) -> URL? {
        var comps = URLComponents(string: "\(apiBase)/api/ota")
        comps?.queryItems = [
            .init(name: "ipa", value: ipa),
            .init(name: "bundleId", value: bundleId),
            .init(name: "version", value: version),
            .init(name: "title", value: title)
        ]
        return comps?.url
    }
}