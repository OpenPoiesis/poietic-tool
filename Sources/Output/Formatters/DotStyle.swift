//
//  DotStyle.swift
//  
//
//  Created by Stefan Urbanek on 18/07/2022.
//
import PoieticCore

/// Object that encapsulates multiple styles for nodes and edges of a Graphviz
/// graph.
///
final class DotStyle: Sendable {
    /// List of edge styles
    let edgeStyles: [DotEdgeStyle]
    /// List of node styles
    let nodeStyles: [DotNodeStyle]
    
    init(nodes: [DotNodeStyle]? = nil, edges: [DotEdgeStyle]? = nil){
        self.edgeStyles = edges ?? []
        self.nodeStyles = nodes ?? []
    }
}

/// Style of an edge for Graphviz/DOT export.
///
struct DotEdgeStyle: Sendable {
    /// Predicate that determines which edges match this style.
    ///
    let predicate: Predicate

    /// List of attributes to apply to the edge.
    ///
    let attributes: [String:String]

    /// Creates a Graphviz edge style for edges that match the predicate
    /// `predicate`. The style is defined by the `attributes`.
    ///
    init(predicate: Predicate, attributes: [String:String]) {
        self.predicate = predicate
        self.attributes = attributes
    }
}

/// Style of a node for Graphviz/DOT export.
///
struct DotNodeStyle: Sendable {
    /// Predicate that determines which nodes match this style.
    ///
    let predicate: Predicate

    /// List of attributes to apply to the edge.
    ///
    let attributes: [String:String]
    
    /// Creates a Graphviz node style for nodes that match the predicate
    /// `predicate`. The style is defined by the `attributes`.
    ///
    init(predicate: Predicate, attributes: [String:String]) {
        self.predicate = predicate
        self.attributes = attributes
    }
}
