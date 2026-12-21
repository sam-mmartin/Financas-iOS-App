//
//  ImportacaoViagem.swift
//  finance.app
//
//  Created by Samuel on 21/11/26.
//
import Foundation
import ContratoViagemFinancas

/// Para qual categoria do finance-app vai cada categoria do travel-manager.
nonisolated enum MapaCategorias {
    /// Para onde vai um código desconhecido.
    static let reserva = "Viagem"
    
    static let padrao: [String: String] = [
        "combustivel": "Transporte",
        "pedagio": "Transporte",
        "alimentacao": "Alimentação",
        "hotel": "Viagem",
        "outros": "Viagem",
    ]
    
    static func nome(para codigo: String, em mapa: [String: String] = padrao) -> String {
        mapa[codigo] ?? reserva
    }
    
    /// O ícone de uma categoria que a importação precisar criar.
    static func icone(paraNovaCategoria nome: String) -> String {
        switch NomeCategoria.chave(nome) {
        case NomeCategoria.chave("Viagem"): "suitcase"
        case NomeCategoria.chave("Transporte"): "car"
        case NomeCategoria.chave("Alimentação"): "fork.knife"
        default: "tag"
        }
    }
    
    /// O nome da categoria de origem, para a tela de revisão.
    static func nomeDeOrigem(_ codigo: String) -> String {
        switch codigo {
        case "combustivel": "Combustível"
        case "alimentacao": "Alimentação"
        case "hotel": "Hotel"
        case "pedagio": "Pedágio"
        case "outros": "Outros"
        default: codigo.capitalized
        }
    }
}

/// O que a pessoa escolhe na tela de revisão.
nonisolated struct OpcoesImportacaoViagem: Equatable {
    /// PIX: no crédito, as despesas também estariam na fatura do cartão, que já é
    /// lançada como despesa.
    var forma: FormaPagamento = .pix
    var pagas = true
    var nomeDaViagemNaDescricao = true
    /// Código de origem → nome da categoria no finance-app.
    var categorias: [String: String] = MapaCategorias.padrao
    
    func categoria(para codigo: String) -> String {
        MapaCategorias.nome(para: codigo, em: categorias)
    }
    
    /// No crédito, as despesas também estarão na fatura do cartão. Como a fatura é
    /// lançada como despesa, importar as duas contaria o mesmo gasto duas vezes.
    var avisoDoCredito: String? {
        guard forma == .credito else {
            return nil
        }
        
        return "No crédito, estas despesas também estarão na fatura do cartão. Se a fatura já é lançada como despesa, elas contariam duas vezes: desmarque as que foram pagas no cartão."
    }
    
    /// "Posto Shell · Floripa", ou só "Posto Shell".
    func descricao(de item: PacoteDespesasViagem.Item,
                   viagem: PacoteDespesasViagem.Viagem) -> String {
        let texto = Busca.termo(item.descricao) ?? item.descricao
        
        guard nomeDaViagemNaDescricao, let nome = Busca.termo(viagem.nome) else {
            return texto
        }
        
        return "\(texto) · \(nome)"
    }
}
