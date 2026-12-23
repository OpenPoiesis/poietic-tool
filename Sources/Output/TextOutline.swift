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

    // MARK: - Basic Text Formatting

    func toText() -> String {
        var text: String = ""
        let width = self.maxItemTitleWidth()
        for section in self.sections {
            text += "\n" + section.title + "\n\n"
            for item in section.items {
                text += item.title.padded(toWidth: width) + ": " + item.value + "\n"
            }
        }
        return text
    }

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
