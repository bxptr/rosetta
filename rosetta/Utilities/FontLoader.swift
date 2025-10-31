import Foundation
import CoreText

enum FontLoader {
    static func registerInterFonts() {
        registerFont(named: "Inter-Regular", fileExtension: "ttf")
        registerFont(named: "Inter-Medium", fileExtension: "ttf")
        registerFont(named: "Inter-SemiBold", fileExtension: "ttf")
    }

    private static func registerFont(named: String, fileExtension: String) {
        let searchBundles: [Bundle] = [Bundle.main] + Bundle.allBundles
        let searchSubdirectories: [String?] = ["Fonts/Inter", "Fonts", nil]

        guard let url = searchBundles.compactMap({ bundle in
            searchSubdirectories.compactMap { subdir in
                bundle.url(forResource: named, withExtension: fileExtension, subdirectory: subdir)
            }.first
        }).first else {
            return
        }

        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}
