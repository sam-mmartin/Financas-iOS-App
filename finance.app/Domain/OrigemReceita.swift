//
//  OrigemReceita.swift
//  finance.app
//
//  Created by Samuel on 01/11/26.
//
import Foundation

nonisolated enum OrigemReceita: String, Codable, OpcaoExibivel {
    case salario
    case freelance
    case rendimentos
    case vendas
    case reembolso
    case auxilio
    case pontos
    case outra
    
    var id: Self {self}
    
    var nome: String {
        switch self {
        case .salario: "Salário"
        case .freelance: "Freelance / serviços"
        case .rendimentos: "Rendimentos"
        case .vendas: "Vendas"
        case .reembolso: "Reembolso"
        case .auxilio: "Auxílios"
        case .pontos: "Programa de pontos"
        case .outra: "Outros"
        }
    }
    
    var icone: String {
        switch self {
        case .salario: "briefcase"
        case .freelance: "hammer"
        case .rendimentos: "chart.line.uptrend.xyaxis"
        case .vendas: "cart"
        case .reembolso: "arrow.uturn.backward"
        case .auxilio: "hand.raised"
        case .pontos: "star.circle"
        case .outra: "ellipsis.circle"
        }
    }
}


