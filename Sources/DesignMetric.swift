//
//  DesignMetric.swift
//  poietic
//
//  Created by Stefan Urbanek on 23/12/2026.
//
import PoieticCore
import PoieticFlows

struct DesignMetric {
    let key: String
    let label: String
    let section: String
    let compute: (DesignMetricContext) -> DesignMetricValue?
    
    internal init(key: String,
                  label: String,
                  section: String,
                  compute: @escaping (DesignMetricContext) -> DesignMetricValue?) {
        self.key = key
        self.label = label
        self.section = section
        self.compute = compute
    }
}

extension DesignMetric { // Formatting
    /// Formatting helper that creates a text outline from metrics and their values.
    static func makeOutline(metrics: [DesignMetric], values: [String: DesignMetricValue]) -> TextOutline {
        var sectionOrder: [String] = []
        var itemsBySection: [String: [TextOutline.Item]] = [:]

        for metric in metrics {
            guard let value = values[metric.key] else { continue }
            if itemsBySection[metric.section] == nil {
                sectionOrder.append(metric.section)
            }
            itemsBySection[metric.section, default: []].append(
                TextOutline.Item(title: metric.label, value: value.displayText)
            )
        }

        return TextOutline(sections: sectionOrder.map {
            TextOutline.Section(title: $0, items: itemsBySection[$0] ?? [])
        })
    }
}

struct DesignMetricContext {
    let design: Design
    let world: World?
    let composite: CompositeVersion?
    let location: String

    func designInfoString(_ name: String) -> String? {
        guard let composite,
              let info = composite.filter(type: BasicDomain.Types.DesignInfo).first,
              let value = info[name] else { return nil }
        return try? value.stringValue()
    }

    var simulationSettings: SimulationTimeSettings? {
        guard let composite,
              let object = composite.first(trait: StockFlowDomain.Traits.StockFlowSimulationSettings) else { return nil }
        return SimulationTimeSettings(fromObject: object)
    }
}

enum DesignMetricValue: Sendable {
    case int(Int)
    case double(Double)
    case string(String)
    case id(PersistentID)
    case idList([PersistentID])
    case idMap([String: PersistentID])
    
    var displayText: String {
        switch self {
        case .int(let value):
            return String(value)
        case .double(let value):
            return String(value)
        case .string(let value):
            return value
        case .id(let value):
            return value.stringValue
        case .idList(let values):
            return "[" + values.map { $0.stringValue }.joined(separator: ", ") + "]"
        case .idMap(let values):
            return values.keys.sorted().map { key in
                "\(key):\(values[key]!.stringValue)"
            }.joined(separator: " ")
        }
    }
}

extension DesignMetricValue: Encodable {
    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .int(let value):
            try container.encode(value)
        case .double(let value):
            try container.encode(value)
        case .string(let value):
            try container.encode(value)
        case .id(let value):
            try container.encode(value.stringValue)
        case .idList(let values):
            try container.encode(values.map { $0.stringValue })
        case .idMap(let values):
            try container.encode(values.mapValues { $0.stringValue })
        }
    }
}


