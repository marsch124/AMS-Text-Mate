import Foundation

public enum Parcel {
    public static func find(_ text: String) -> (carrier: String, number: String, url: URL)? {
        let n = text.filter { !$0.isWhitespace }.uppercased()
        guard !n.isEmpty, n.count <= 40, n.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) else { return nil }
        let carrier: String, link: String
        if matches(n, "^1Z[A-Z0-9]{16}$") {
            carrier = "UPS"; link = "https://www.ups.com/track?tracknum=" + n
        } else if matches(n, "^[A-Z]{2}[0-9]{9}[A-Z]{2}$") || matches(n, "^[0-9]{18}$") || matches(n, "^00[0-9]{18}$") {
            carrier = "PostNord"; link = "https://tracking.postnord.com/se/tracking?id=" + n
        } else if matches(n, "^(JJD|JVGL)[0-9]{10,}$") {
            carrier = "DHL"; link = "https://www.dhl.com/se-en/home/tracking.html?tracking-id=" + n
        } else {
            return nil
        }
        guard let url = URL(string: link) else { return nil }
        return (carrier, n, url)
    }

    private static func matches(_ s: String, _ pattern: String) -> Bool {
        s.range(of: pattern, options: .regularExpression) != nil
    }
}
