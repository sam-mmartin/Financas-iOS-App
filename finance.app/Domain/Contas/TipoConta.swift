//
//  TipoConta.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation

/// Um código desconhecido no banco (como o antigo "cartaoCredito", vindo de um
/// backup ou planilha) aparece como "Outra": `Conta.tipo` cai nela.
nonisolated enum TipoConta: String, Codable, Sendable, OpcaoExibivel {
    case corrente
    case poupanca
    case carteira
    case investimento
    case outra
    
    var id: Self { self }
    
    var nome: String {
        switch self {
        case .corrente: "Conta corrente"
        case .poupanca: "Poupança"
        case .carteira: "Carteira (dinheiro)"
        case .investimento: "Investimento"
        case .outra: "Outra"
        }
    }
    
    var icone: String {
        switch self {
        case .corrente: "building.columns"
        case .poupanca: "banknote"
        case .carteira: "wallet.pass"
        case .investimento: "chart.line.uptrend.xyaxis"
        case .outra: "ellipsis.circle"
        }
    }
}
