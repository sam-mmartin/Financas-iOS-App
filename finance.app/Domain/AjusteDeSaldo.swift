//
//  AjusteDeSaldo.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation

/// Acerta o saldo registrado com o saldo real (extrato, dinheiro na carteira): a
/// diferença vira uma receita ou despesa "Desconhecido", já efetivada, na conta.
nonisolated enum AjusteDeSaldo {
    static let descricao = "Desconhecido"
    
    nonisolated enum Lancamento: Equatable, Sendable {
        case nenhum
        case receita(Decimal)
        case despesa(Decimal)
    }
    
    nonisolated enum Erro: Error, Equatable {
        case casasDemais
    }
    
    /// O que lançar para o registrado passar a valer o real.
    static func lancamento(registrado: Decimal, real: Decimal) -> Lancamento {
        let diferenca = real - registrado
        
        if diferenca > 0 {
            return .receita(diferenca)
        }
        
        if diferenca < 0 {
            return .despesa(-diferenca)
        }
        
        return .nenhum
    }
    
    /// O saldo digitado com o sinal: o teclado numérico não tem o menos, então a
    /// tela pede o valor positivo e um interruptor diz se é negativo.
    static func comSinal(_ valor: Decimal?, negativo: Bool) -> Decimal? {
        valor.map { negativo ? -abs($0) : abs($0) }
    }
    
    /// O que a tela mostra antes de confirmar.
    static func resumo(_ lancamento: Lancamento, locale: Locale = .current) -> String {
        switch lancamento {
        case .nenhum:
            "O saldo já bate com o do app: nada será lançado."
        case .receita(let valor):
            "Será lançada uma receita “\(descricao)” de \(valor.formatted(.reais(locale: locale))), já recebida, nesta conta."
        case .despesa(let valor):
            "Será lançada uma despesa “\(descricao)” de \(valor.formatted(.reais(locale: locale))), já paga, nesta conta."
        }
    }
}

nonisolated extension AjusteDeSaldo.Erro: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .casasDemais:
            "Use no máximo duas casas decimais no saldo."
        }
    }
}
