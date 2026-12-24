//
//  DesignMetric+Catalog.swift
//  poietic
//
//  Created by Stefan Urbanek on 23/12/2026.
//
//  Desired final location: PoieticCore (design-level metrics); simulation metrics to PoieticFlows.
//

nonisolated(unsafe) let DesignMetrics: [DesignMetric] = [
    // MARK: - Design
    
    DesignMetric(key: "location", label: "Location", section: "Design")
        { .string($0.location) },

    DesignMetric(key: "title", label: "Title", section: "Design")
        { $0.designInfoString("title").map { .string($0) } },

    DesignMetric(key: "author", label: "Author", section: "Design")
        { $0.designInfoString("author").map { .string($0) } },

    DesignMetric(key: "license", label: "License", section: "Design")
        { $0.designInfoString("license").map { .string($0) } },

    DesignMetric(key: "composite_count", label: "Composite count", section: "Design")
        { .int($0.design.composites.count) },

    DesignMetric(key: "composite_version_count", label: "Composite version count", section: "Design")
        { .int($0.design.compositeVersions.count) },

    DesignMetric(key: "main_composite_id", label: "Main composite", section: "Design") {
        guard let id = $0.design.mainCompositeID else { return nil }
        return .id(id)
    },

    DesignMetric(key: "object_count", label: "Object count", section: "Design") {
        let objects = Set($0.design.objectVersions.map { $0.objectID })
        return .int(objects.count)
    },

    DesignMetric(key: "object_version_count", label: "Object version count", section: "Design")
        { .int($0.design.objectVersions.count) },

    DesignMetric(key: "history_point_count", label: "History point count", section: "Design") {
        let history = $0.design.history
        let head = history.headID == nil ? 0 : 1
        return .int(history.undoPoints.count + head + history.redoPoints.count)
    },

    DesignMetric(key: "undoable_points_count", label: "Undoable points count", section: "Design")
        { .int($0.design.history.undoPoints.count) },

    DesignMetric(key: "redoable_points_count", label: "Redoable points count", section: "Design")
        { .int($0.design.history.redoPoints.count) },

    DesignMetric(key: "roots", label: "Roots", section: "Design") {
        guard !$0.design.roots.isEmpty else { return nil }
        return .idMap($0.design.roots.mapValues { $0.compositeID })
    },

    // MARK: - Composite
    
    DesignMetric(key: "composite_id", label: "Composite", section: "Composite") {
        guard let composite = $0.composite else { return nil }
        return .id(composite.compositeID)
    },

    DesignMetric(key: "composite_version_id", label: "Version", section: "Composite") {
        guard let composite = $0.composite else { return nil }
        return .id(composite.id)
    },

    DesignMetric(key: "composite_object_count", label: "Object count", section: "Composite") {
        guard let composite = $0.composite else { return nil }
        return .int(composite.objects.count)
    },

    DesignMetric(key: "nodes", label: "Nodes", section: "Composite") {
        guard let composite = $0.composite else { return nil }
        return .idList(composite.nodeKeys)
    },

    DesignMetric(key: "edges", label: "Edges", section: "Composite") {
        guard let composite = $0.composite else { return nil }
        return .idList(composite.edgeKeys)
    },

    DesignMetric(key: "unstructured_count", label: "Unstructured", section: "Composite") {
        guard let composite = $0.composite else { return nil }
        let count = composite.filter { $0.topology.type == .unstructured }.count
        return .int(count)
    },

    // MARK: - Simulation
    
    DesignMetric(key: "simulation_start_time", label: "Start time", section: "Simulation") {
        guard let settings = $0.simulationSettings else { return nil }
        return .double(settings.startTime)
    },

    DesignMetric(key: "simulation_final_time", label: "Final time", section: "Simulation") {
        guard let settings = $0.simulationSettings else { return nil }
        return .double(settings.finalTime)
    },

    DesignMetric(key: "simulation_time_step", label: "Time step", section: "Simulation") {
        guard let settings = $0.simulationSettings else { return nil }
        return .double(settings.timeStep)
    },
]
