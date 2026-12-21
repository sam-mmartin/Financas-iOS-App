//
//  ComparacaoMensal.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation

/// Um valor deste mês ao lado do mesmo valor no mês anterior.
nonisolated struct Variacao: Equatable {
    let atual: Decimal
    let anterior: Decimal
    
    var diferenca: Decimal {
        atual - anterior
    }
    
    /// A diferença sobre o módulo do mês anterior: um saldo de –100 para 100 é +200%,
    /// não –200%. `nil` quando o mês anterior foi zero: não existe "x% a mais" que nada.
    var percentual: Double? {
        guard anterior != 0 else {
            return nil
        }
        
        return NSDecimalNumber(decimal: diferenca / abs(anterior)).doubleValue
    }
}

/// O mês na tela comparado ao anterior, pelos totais previstos (os mesmos do Resumo).
nonisolated struct ComparacaoMensal: Equatable {
    let receitas: Variacao
    let despesas: Variacao
    let saldoPrevisto: Variacao
    
    init(atual: Apuracao, anterior: Apuracao) {
        receitas = Variacao(atual: atual.totalReceitas, anterior: anterior.totalReceitas)
        despesas = Variacao(atual: atual.totalDespesas, anterior: anterior.totalDespesas)
        saldoPrevisto = Variacao(atual: atual.saldoPrevisto, anterior: anterior.saldoPrevisto)
    }
}
