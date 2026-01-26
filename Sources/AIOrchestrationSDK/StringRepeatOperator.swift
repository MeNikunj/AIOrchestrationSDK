// Utility operator used for console separators (e.g. "=" * 60)

extension String {
    static func * (left: String, right: Int) -> String {
        String(repeating: left, count: right)
    }
}
