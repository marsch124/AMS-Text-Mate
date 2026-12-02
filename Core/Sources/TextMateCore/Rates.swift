import Foundation

/// Currency rates from the European Central Bank's public daily file.
public enum Rates {
    /// Units of each currency per 1 EUR, with "EUR": 1 added. Empty when the data is not that file.
    public static func parse(ecbXML: Data) -> [String: Double] {
        let delegate = ECBDelegate()
        let parser = XMLParser(data: ecbXML)
        parser.delegate = delegate
        _ = parser.parse()
        if delegate.rates.isEmpty { return [:] }
        var out = delegate.rates
        out["EUR"] = 1
        return out
    }

    /// The amount in Swedish kronor, or nil when a rate is missing.
    public static func sek(_ amount: Money.Amount, rates: [String: Double]) -> Double? {
        guard let from = rates[amount.code], from > 0, let sek = rates["SEK"] else { return nil }
        return amount.value / from * sek
    }
}

private final class ECBDelegate: NSObject, XMLParserDelegate {
    var rates: [String: Double] = [:]
    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        guard elementName == "Cube", let code = attributeDict["currency"], let r = attributeDict["rate"],
              let v = Double(r), v > 0, code.count == 3 else { return }
        rates[code.uppercased()] = v
    }
}
