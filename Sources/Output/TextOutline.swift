//
//  TextOutline.swift
//  poietic
//
//  Created by Stefan Urbanek on 23/12/2026.
//

struct TextOutline: Encodable {
    struct Section: Encodable {
        let title: String
        let items: [Item]
    }
    struct Item: Encodable {
        let title: String
        let value: String
    }
    let sections: [Section]

    /// Pad item titles within each section rather than across the whole
    /// outline. Useful when sections have very different title lengths.
    let perSectionWidth: Bool

    init(sections: [Section], perSectionWidth: Bool = false) {
        self.sections = sections
        self.perSectionWidth = perSectionWidth
    }

    // MARK: - Basic Text Formatting

    func maxItemTitleWidth() -> Int {
        var width = 0
        for section in sections {
            for item in section.items {
                width = max(width, item.title.count)
            }
        }
        return width
    }
}
