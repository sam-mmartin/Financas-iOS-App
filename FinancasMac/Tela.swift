//
//  Tela.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
/// Os itens da barra lateral.
nonisolated enum Tela: Hashable, Identifiable {
    case resumo, despesas, receitas, transferencias
    case contas, categorias, recorrentes, mapa
    case sincronizacao, dados
    
    static let doMes: [Tela] = [.resumo, .despesas, .receitas, .transferencias]
    static let cadastros: [Tela] = [.contas, .categorias, .recorrentes, .mapa]
    static let doApp: [Tela] = [.sincronizacao, .dados]
    
    var id: Self { self }
    
    var titulo: String {
        switch self {
        case .resumo: "Resumo"
        case .despesas: "Despesas"
        case .receitas: "Receitas"
        case .transferencias: "Transferências"
        case .contas: "Contas"
        case .categorias: "Categorias"
        case .recorrentes: "Despesas recorrentes"
        case .mapa: "Mapa das despesas"
        case .sincronizacao: "Sincronização"
        case .dados: "Dados"
        }
    }
    
    var icone: String {
        switch self {
        case .resumo: "chart.pie"
        case .despesas: "arrow.down.circle"
        case .receitas: "arrow.up.circle"
        case .transferencias: "arrow.left.arrow.right"
        case .contas: "building.columns"
        case .categorias: "tag"
        case .recorrentes: "arrow.triangle.2.circlepath"
        case .mapa: "map"
        case .sincronizacao: "icloud"
        case .dados: "externaldrive"
        }
    }
}
