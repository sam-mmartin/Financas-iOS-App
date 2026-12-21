//
//  ResumoDoPeriodo.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation

/// A montagem do Resumo a partir dos lançamentos do período (os 6 meses do gráfico,
/// que contêm o mês da tela e o anterior).
///
/// Duas rotas para a apuração do mês, de propósito: aqui, só o que já está gravado
/// (o app gera as recorrências ao abrir); no widget (`Apuracao.doMes`), também as
/// recorrências ainda não geradas, porque ele roda sem o app ter aberto no mês novo.
nonisolated struct ResumoDoPeriodo: Equatable {
    nonisolated struct Lancamento: Equatable, Sendable {
        let data: Date
        let valor: Decimal
        /// Paga, para despesa; recebida, para receita.
        let efetivado: Bool
    }
    
    /// Do mais antigo ao mês da tela.
    let meses: [Mes]
    let apuracao: Apuracao
    let mesVazio: Bool
    let pontos: [PontoMensal]
    /// `nil` quando o mês anterior não tem lançamentos.
    let comparacao: ComparacaoMensal?
    
    var mesAnterior: Mes? {
        meses.count >= 2 ? meses[meses.count - 2] : nil
    }
    
    var periodoVazio: Bool {
        pontos.allSatisfy {
            $0.receitas == 0 && $0.despesas == 0
        }
    }
    
    init(mes: Mes, quantidade: Int = 6, receitas: [Lancamento], despesas: [Lancamento]) {
        let meses = EvolucaoMensal.meses(terminandoEm: mes, quantidade: quantidade)
        let atual = Self.apurar(mes, receitas: receitas, despesas: despesas)
        
        self.meses = meses
        apuracao = atual.apuracao
        mesVazio = atual.vazio
        pontos = EvolucaoMensal.pontos(meses: meses,
                                       receitas: receitas.lazy.map { ($0.data, $0.valor) },
                                       despesas: despesas.lazy.map { ($0.data, $0.valor) })
        
        if meses.count >= 2 {
            let anterior = Self.apurar(meses[meses.count - 2], receitas: receitas, despesas: despesas)
            comparacao = anterior.vazio ? nil : ComparacaoMensal(atual: atual.apuracao,
                                                                 anterior: anterior.apuracao)
        } else {
            comparacao = nil
        }
    }
    
    private static func apurar(_ mes: Mes,
                               receitas: [Lancamento],
                               despesas: [Lancamento]) -> (apuracao: Apuracao, vazio: Bool) {
        let doMesReceitas = receitas.filter { mes.contem($0.data) }
        let doMesDespesas = despesas.filter { mes.contem($0.data) }
        
        let apuracao = Apuracao(
            receitas: doMesReceitas.map { Apuracao.ItemReceita(valor: $0.valor, recebida: $0.efetivado) },
            despesas: doMesDespesas.map { Apuracao.ItemDespesa(valor: $0.valor, paga: $0.efetivado) })
        
        return (apuracao, doMesReceitas.isEmpty && doMesDespesas.isEmpty)
    }
}
