//
//  EvolucaoMensal.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation

/// Totais previstos de um mês, para o gráfico da evolução.
nonisolated struct PontoMensal: Identifiable, Equatable {
    let mes: Date
    let receitas: Decimal
    let despesas: Decimal
    
    var saldo: Decimal {
        receitas - despesas
    }
    
    var id: Date { mes }
}

nonisolated enum EvolucaoMensal {
    /// Os `quantidade` meses que terminam em `mes`, do mais antigo para o mais recente.
    static func meses(terminandoEm mes: Mes, quantidade: Int) -> [Mes] {
        var meses = [mes]
        
        while meses.count < max(quantidade, 1) {
            meses.insert(meses[0].anterior, at: 0)
        }
        
        return meses
    }
    
    /// Soma receitas e despesas em cada mês. Lançamentos fora dos meses são ignorados;
    /// um mês sem lançamentos fica com zero (o gráfico mostra o vazio, não pula o mês).
    static func pontos(meses: [Mes],
                       receitas: some Sequence<(Date, Decimal)>,
                       despesas: some Sequence<(Date, Decimal)>) -> [PontoMensal] {
        var somaReceitas = Array(repeating: Decimal.zero, count: meses.count)
        var somaDespesas = Array(repeating: Decimal.zero, count: meses.count)
        
        for (data, valor) in receitas {
            if let indice = meses.firstIndex(where: { $0.contem(data) }) {
                somaReceitas[indice] += valor
            }
        }
        
        for (data, valor) in despesas {
            if let indice = meses.firstIndex(where: { $0.contem(data) }) {
                somaDespesas[indice] += valor
            }
        }
        
        return meses.indices.map {
            PontoMensal(mes: meses[$0].inicio,
                        receitas: somaReceitas[$0],
                        despesas: somaDespesas[$0])
        }
    }
}
