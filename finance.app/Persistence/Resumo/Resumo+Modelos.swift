//
//  Resumo+Modelos.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation
import SwiftData

/// O mês lido uma vez: as despesas, as receitas e as recorrências cujo lançamento
/// ainda não foi gerado. As apurações (de todos os lançamentos ou só dos sem conta)
/// saem daqui sem buscar de novo.
struct LancamentosDoMes {
    let despesas: [Despesa]
    let receitas: [Receita]
    /// Recorrências do mês ainda não geradas: entram como despesas a pagar.
    let previstas: [Recorrencia]
    
    @MainActor
    static func ler(_ mes: Mes, em contexto: ModelContext, hoje: Date = .now, calendario: Calendar = .current) throws -> LancamentosDoMes {
        LancamentosDoMes(despesas: try contexto.fetch(FetchDescriptor(predicate: Despesa.doMes(mes))),
                         receitas: try contexto.fetch(FetchDescriptor(predicate: Receita.doMes(mes))),
                         previstas: try Recorrencia.comLancamentoAGerar(em: mes, contexto: contexto,
                                                                        hoje: hoje, calendario: calendario))
    }
    
    /// - Parameter soSemConta: só os lançamentos e as recorrências sem conta (a
    ///   parte do saldo que não passa pelas contas).
    @MainActor
    func vazio(soSemConta: Bool = false) -> Bool {
        !despesas.contains { entra($0.conta, soSemConta) }
        && !receitas.contains { entra($0.conta, soSemConta) }
        && !previstas.contains { entra($0.conta, soSemConta) }
    }
    
    @MainActor
    func apuracao(soSemConta: Bool = false) -> Apuracao {
        Apuracao(
            receitas: receitas
                .filter { entra($0.conta, soSemConta) }
                .map { Apuracao.ItemReceita(valor: $0.valor, recebida: $0.recebida) },
            despesas: despesas
                .filter { entra($0.conta, soSemConta) }
                .map { Apuracao.ItemDespesa(valor: $0.valor, paga: $0.paga) }
            + previstas
                .filter { entra($0.conta, soSemConta) }
                .map { Apuracao.ItemDespesa(valor: $0.valor, paga: false) })
    }
    
    /// As recorrências com conta ainda não geradas: saem do previsto das contas.
    @MainActor
    var aGerarNasContas: Decimal {
        previstas
            .filter { $0.conta != nil }
            .reduce(Decimal(0)) { $0 + $1.valor }
    }
    
    private func entra(_ conta: Conta?, _ soSemConta: Bool) -> Bool {
        !soSemConta || conta == nil
    }
}

extension Apuracao {
    /// - Parameter soSemConta: só os lançamentos e as recorrências sem conta.
    /// - Returns: `nil` quando não sobra nada no mês.
    @MainActor
    static func doMes(_ mes: Mes, em contexto: ModelContext, hoje: Date = .now, calendario: Calendar = .current, soSemConta: Bool = false) throws -> Apuracao? {
        let lidos = try LancamentosDoMes.ler(mes, em: contexto, hoje: hoje, calendario: calendario)
        
        return lidos.vazio(soSemConta: soSemConta) ? nil : lidos.apuracao(soSemConta: soSemConta)
    }
}

extension Recorrencia {
    /// As recorrências cujo lançamento do mês ainda não foi gerado. O widget as
    /// conta porque roda sem o app ter aberto no mês novo.
    @MainActor
    static func comLancamentoAGerar(em mes: Mes, contexto: ModelContext, hoje: Date, calendario: Calendar) throws -> [Recorrencia] {
        try contexto.fetch(FetchDescriptor<Recorrencia>()).filter {
            $0.lancamentoPendente(em: mes, hoje: hoje, calendario: calendario)
        }
    }
}

extension Distribuicao where Opcao == FormaPagamento {
    @MainActor
    init(despesas: [Despesa]) {
        self.init(despesas.lazy.map {
            ($0.formaPagamento, $0.valor)
        })
    }
}

extension Distribuicao where Opcao == OrigemReceita {
    @MainActor
    init(receitas: [Receita]) {
        self.init(receitas.lazy.map {
            ($0.origem, $0.valor)
        })
    }
}

extension GastosPorCategoria where Chave == Categoria {
    @MainActor
    init(categorias: [Categoria], despesas: [Despesa]) {
        self.init(categorias: categorias.map {
            ($0, $0.orcamentoMensal)
        },
                  despesas: despesas.lazy.map {
            ($0.categoria, $0.valor)
        })
    }
}

extension ResumoDoPeriodo.Lancamento {
    @MainActor
    init(_ despesa: Despesa) {
        self.init(data: despesa.data,
                  valor: despesa.valor,
                  efetivado: despesa.paga)
    }
    
    @MainActor
    init(_ receita: Receita) {
        self.init(data: receita.data,
                  valor: receita.valor,
                  efetivado: receita.recebida)
    }
}
