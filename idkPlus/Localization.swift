import Foundation
import Combine

final class L10n: ObservableObject {
    static let shared = L10n()
    @Published var revision = 0

    private let defaults = UserDefaults.standard
    private let langKey = "idk_lang"
    private var cache: [String: String] = [:]
    private let cacheURL: URL = {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("l10n_cache.json")
    }()
    private var translating = false

    static let supported: [String] = ["ar","en","fr","es","de","tr","ru","zh-Hans","ja","ko"]
    static let nativeNames: [String: String] = [
        "ar":"العربية","en":"English","fr":"Français","es":"Español","de":"Deutsch",
        "tr":"Türkçe","ru":"Русский","zh-Hans":"简体中文","ja":"日本語","ko":"한국어"
    ]

    var language: String {
        get { defaults.string(forKey: langKey) ?? defaultLang() }
        set {
            defaults.set(newValue, forKey: langKey)
            revision += 1
            Task { await ensureTranslated() }
        }
    }

    private init() {
        loadCache()
        if !["ar","en"].contains(language) { Task { await ensureTranslated() } }
    }

    private func defaultLang() -> String {
        let code = Locale.current.language.languageCode?.identifier ?? "en"
        if code == "zh" { return "zh-Hans" }
        return Self.supported.contains(code) ? code : "en"
    }

    func t(_ key: String) -> String {
        if language == "ar" { return Self.ar[key] ?? Self.en[key] ?? key }
        if language == "en" { return Self.en[key] ?? key }
        if let v = cache["\(language)|\(key)"] { return v }
        return Self.en[key] ?? key
    }

    func f(_ key: String, _ args: CVarArg...) -> String {
        return String(format: t(key), arguments: args)
    }

    private func loadCache() {
        if let data = try? Data(contentsOf: cacheURL),
           let dict = try? JSONDecoder().decode([String:String].self, from: data) { cache = dict }
    }
    private func saveCache() {
        if let data = try? JSONEncoder().encode(cache) { try? data.write(to: cacheURL) }
    }

    func ensureTranslated() async {
        guard !["ar","en"].contains(language), !translating else { return }
        translating = true
        defer { translating = false }
        var changed = false
        let lang = language
        for (key, en) in Self.en {
            if en.contains("%") { continue }
            let ck = "\(lang)|\(key)"
            if cache[ck] != nil { continue }
            let tr = await Translator.shared.translate(en, to: lang)
            if tr != en && !tr.isEmpty { cache[ck] = tr; changed = true }
        }
        if changed {
            saveCache()
            DispatchQueue.main.async { self.revision += 1 }
        }
    }

    static let en: [String:String] = [
        "app.name":"idk plus",
        "common.cancel":"Cancel","common.ok":"OK","common.close":"Close","common.done":"Done",
        "tab.store":"Store","tab.certs":"Certificates","tab.settings":"Settings",
        "onboard.title":"Welcome to idk plus",
        "onboard.subtitle":"Verify your device to continue",
        "onboard.auto.title":"Automatic extraction",
        "onboard.auto.desc":"Install the profile, then the app opens automatically with your UDID.",
        "onboard.auto.button":"Download UDID Profile",
        "onboard.or":"or",
        "onboard.manual.title":"Manual entry",
        "onboard.manual.placeholder":"00008120-001A2B3C4D5E6F7G",
        "onboard.manual.check":"Check subscription",
        "onboard.manual.paste":"Paste",
        "onboard.manual.valid":"Valid format",
        "onboard.manual.invalid":"Invalid format",
        "sub.loading":"Checking...",
        "sub.udid":"Your UDID","sub.copy":"Copy UDID","sub.copied":"Copied","sub.change":"Change UDID",
        "sub.not_subscribed":"Not subscribed","sub.revoked":"Subscription revoked",
        "sub.suspended":"Subscription suspended","sub.expired":"Subscription expired",
        "sub.not_subscribed.desc":"This device is not registered. Copy your UDID and send it to the developer.",
        "sub.revoked.desc":"Your subscription was revoked. Contact the developer.",
        "sub.suspended.desc":"Your subscription is temporarily suspended.",
        "sub.expired.desc":"Your subscription has expired. Renew to continue.",
        "sub.pending":"Preparing...","sub.signing":"Signing in progress...","sub.sign_error":"Signing failed",
        "sub.ready":"Ready to install","sub.ready.desc":"Hello %@, you can install now.",
        "sub.install":"Install App","sub.retry":"Retry","sub.contact":"Contact Developer","sub.error":"Error","sub.update":"Refresh",
        "store.title":"Store","store.search":"Search for apps...","store.empty":"No apps found",
        "store.loading":"Loading apps...","store.retry":"Retry","store.refresh":"Refresh",
        "app.uploaded_by":"Uploaded by dev idk","app.description":"Description","app.versions":"Versions",
        "app.install":"Install","app.bundle":"Bundle ID","app.version":"Version","app.developer":"Developer",
        "app.translating":"Translating...","app.sign_with_cert":"Sign with my certificate & install",
        "app.copy_url":"Copy Download URL",
        "cert.title":"Certificates","cert.empty":"No certificates yet",
        "cert.empty.desc":"Import your .p12 certificate to sign and install apps.",
        "cert.add":"Import Certificate","cert.import_title":"Import Certificate",
        "cert.p12":"Certificate (.p12)","cert.provision":"Provisioning Profile","cert.password":"Password","cert.name":"Name (optional)",
        "cert.import":"Import","cert.delete":"Delete","cert.delete.confirm":"Delete this certificate?",
        "cert.expired":"Expired","cert.valid":"Valid","cert.expiring_soon":"Expiring soon","cert.days_left":"%d days left",
        "cert.team":"Team ID","cert.bundle":"Bundle","cert.expires":"Expires","cert.imported":"Imported",
        "cert.error_password":"Wrong password or invalid certificate","cert.error_files":"Please select a .p12 file",
        "cert.success":"Certificate imported",
        "cert.sign_export":"Pick IPA & Sign with Server","cert.signing":"Signing...","cert.sign_success":"Signed successfully",
        "cert.sign_error":"Signing failed","cert.pick_ipa":"Pick an IPA to sign","cert.share":"Share IPA",
        "cert.provision_missing":"Provisioning profile is missing for this certificate",
        "cert.pick_p12":"Select .p12","cert.pick_prov":"Select .mobileprovision",
        "settings.title":"Settings","settings.language":"Language","settings.cache":"Cache","settings.clear_cache":"Clear cache",
        "settings.cache_cleared":"Cache cleared","settings.about":"About","settings.developer":"Developer",
        "settings.terms":"Terms of Use","settings.privacy":"Privacy Policy","settings.version":"Version",
        "settings.account":"Account","settings.logout":"Change UDID",
        "about.title":"About","about.subtitle":"idk plus — your favorite apps, ready to install.",
        "about.developer":"Developer","about.telegram":"Telegram","about.rights":"All rights reserved",
        "dev.title":"Developer","dev.official":"Official and sole developer of idk plus",
        "dev.contact":"Contact","dev.rights":"All intellectual property rights of idk plus are reserved to dev idk.",
        "dev.thanks":"Thank you for using idk plus.",
        "terms.title":"Terms of Use","privacy.title":"Privacy Policy",
        "update.required.title":"Update Required","update.required.desc":"Please update the app to continue.",
        "update.contact":"Contact Developer",
        "loading.checking":"Checking...",
        "err.network":"Network error","err.decoding":"Response error","err.maintenance":"Site under maintenance",
        "err.invalid_url":"Invalid URL","udid.invalid":"Invalid UDID format"
    ]

    static let ar: [String:String] = [
        "app.name":"idk plus",
        "common.cancel":"إلغاء","common.ok":"حسناً","common.close":"إغلاق","common.done":"تم",
        "tab.store":"المتجر","tab.certs":"الشهادات","tab.settings":"الإعدادات",
        "onboard.title":"مرحباً بك في idk plus",
        "onboard.subtitle":"تحقق من جهازك للمتابعة",
        "onboard.auto.title":"استخراج تلقائي",
        "onboard.auto.desc":"ثبّت البروفايل، ثم يعود التطبيق تلقائياً مع UDID جهازك.",
        "onboard.auto.button":"تحميل بروفايل UDID",
        "onboard.or":"أو",
        "onboard.manual.title":"إدخال يدوي",
        "onboard.manual.placeholder":"00008120-001A2B3C4D5E6F7G",
        "onboard.manual.check":"فحص الاشتراك",
        "onboard.manual.paste":"لصق",
        "onboard.manual.valid":"صيغة صحيحة",
        "onboard.manual.invalid":"صيغة غير صحيحة",
        "sub.loading":"جاري الفحص...",
        "sub.udid":"UDID جهازك","sub.copy":"نسخ UDID","sub.copied":"تم النسخ","sub.change":"تغيير UDID",
        "sub.not_subscribed":"غير مشترك","sub.revoked":"اشتراك ملغى",
        "sub.suspended":"اشتراك موقوف","sub.expired":"اشتراك منتهي",
        "sub.not_subscribed.desc":"هذا الجهاز غير مسجل. انسخ UDID وأرسله للمطور.",
        "sub.revoked.desc":"تم إلغاء اشتراك هذا الجهاز. تواصل مع المطور.",
        "sub.suspended.desc":"الاشتراك موقوف مؤقتاً.",
        "sub.expired.desc":"انتهت صلاحية الاشتراك. جدّده للمتابعة.",
        "sub.pending":"جاري التجهيز...","sub.signing":"جاري التوقيع...","sub.sign_error":"فشل التوقيع",
        "sub.ready":"جاهز للتثبيت","sub.ready.desc":"مرحباً %@، يمكنك التثبيت الآن.",
        "sub.install":"تثبيت التطبيق","sub.retry":"إعادة المحاولة","sub.contact":"مراسلة المطور","sub.error":"خطأ","sub.update":"تحديث",
        "store.title":"المتجر","store.search":"ابحث عن تطبيق...","store.empty":"لا توجد تطبيقات",
        "store.loading":"جاري تحميل التطبيقات...","store.retry":"إعادة المحاولة","store.refresh":"تحديث",
        "app.uploaded_by":"تم الرفع بواسطة dev idk","app.description":"الوصف","app.versions":"الإصدارات",
        "app.install":"تثبيت","app.bundle":"معرّف الحزمة","app.version":"الإصدار","app.developer":"المطور",
        "app.translating":"جاري الترجمة...","app.sign_with_cert":"توقيع بشهادتي وتثبيت",
        "app.copy_url":"نسخ رابط التحميل",
        "cert.title":"الشهادات","cert.empty":"لا توجد شهادات بعد",
        "cert.empty.desc":"استورد شهادة p12 لتوقيع وتثبيت التطبيقات.",
        "cert.add":"إضافة شهادة","cert.import_title":"استيراد شهادة",
        "cert.p12":"الشهادة (.p12)","cert.provision":"ملف mobileprovision","cert.password":"كلمة السر","cert.name":"الاسم (اختياري)",
        "cert.import":"استيراد","cert.delete":"حذف","cert.delete.confirm":"حذف هذه الشهادة؟",
        "cert.expired":"منتهية","cert.valid":"صالحة","cert.expiring_soon":"قريبة الانتهاء","cert.days_left":"%d يوم متبقي",
        "cert.team":"معرّف الفريق","cert.bundle":"الحزمة","cert.expires":"تنتهي","cert.imported":"تاريخ الاستيراد",
        "cert.error_password":"كلمة السر خاطئة أو الشهادة غير صالحة","cert.error_files":"الرجاء اختيار ملف .p12",
        "cert.success":"تم استيراد الشهادة",
        "cert.sign_export":"اختر IPA ووقّع عبر السيرفر","cert.signing":"جاري التوقيع...","cert.sign_success":"تم التوقيع بنجاح",
        "cert.sign_error":"فشل التوقيع","cert.pick_ipa":"اختر ملف IPA للتوقيع","cert.share":"مشاركة IPA",
        "cert.provision_missing":"ملف mobileprovision مفقود لهذه الشهادة",
        "cert.pick_p12":"اختر ملف .p12","cert.pick_prov":"اختر ملف .mobileprovision",
        "settings.title":"الإعدادات","settings.language":"اللغة","settings.cache":"الكاش","settings.clear_cache":"مسح الكاش",
        "settings.cache_cleared":"تم مسح الكاش","settings.about":"عن التطبيق","settings.developer":"المطور",
        "settings.terms":"شروط الاستخدام","settings.privacy":"سياسة الخصوصية","settings.version":"الإصدار",
        "settings.account":"الحساب","settings.logout":"تغيير UDID",
        "about.title":"عن التطبيق","about.subtitle":"idk plus — تطبيقاتك المفضلة جاهزة للتثبيت.",
        "about.developer":"المطور","about.telegram":"تيليجرام","about.rights":"جميع الحقوق محفوظة",
        "dev.title":"المطور","dev.official":"المطور الرسمي والوحيد لمشروع idk plus",
        "dev.contact":"تواصل","dev.rights":"جميع حقوق الملكية الفكرية لمشروع idk plus محفوظة لـ dev idk.",
        "dev.thanks":"شكراً لاستخدامك idk plus.",
        "terms.title":"شروط الاستخدام","privacy.title":"سياسة الخصوصية",
        "update.required.title":"يتوفر تحديث","update.required.desc":"الرجاء تحديث التطبيق للمتابعة.",
        "update.contact":"مراسلة المطور",
        "loading.checking":"جاري التحقق...",
        "err.network":"خطأ في الاتصال","err.decoding":"خطأ في الاستجابة","err.maintenance":"الموقع تحت الصيانة",
        "err.invalid_url":"رابط غير صحيح","udid.invalid":"صيغة UDID غير صحيحة"
    ]
}