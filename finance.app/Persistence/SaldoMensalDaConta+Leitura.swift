//
//  SaldoMensalDaConta+Leitura.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import SwiftData

extension SaldoMensalDaConta.Movimento {
    @MainActor
    init(_ despesa: Despesa) {
        self = .despesa(despesa.valor, vencimento: despesa.data, pagaEm: despesa.dataPagamento)
    }
    
    @MainActor
    init(_ receita: Receita) {
        self = .receita(receita.valor, vencimento: receita.data, recebidaEm: receita.dataRecebimento)
    }
}

extension SaldoMensalDaConta {
    /// As despesas, as receitas e as transferências de uma conta como movimentos.
    /// Lê o histórico inteiro: a abertura de um mês depende de tudo o que veio
    /// antes. A conta precisa estar salva, porque o id de um modelo novo só é
    /// definitivo depois do save. Para várias contas, `movimentosPorConta`.
    @MainActor
    static func movimentos(da conta: Conta, em contexto: ModelContext) throws -> [Movimento] {
        let id = conta.persistentModelID
        
        let despesas = try contexto.fetch(FetchDescriptor<Despesa>(predicate: #Predicate {
            $0.conta?.persistentModelID == id
        }))
        let receitas = try contexto.fetch(FetchDescriptor<Receita>(predicate: #Predicate {
            $0.conta?.persistentModelID == id
        }))
        
        return despesas.map { Movimento($0) }
        + receitas.map { Movimento($0) }
        + (try Transferencia.movimentos(da: conta, em: contexto))
    }
    
    /// Os movimentos de todas as contas, pelo `id` da conta: três buscas no total,
    /// em vez de três por conta. É o caminho das telas que mostram todas as contas.
    @MainActor
    static func movimentosPorConta(em contexto: ModelContext) throws -> [UUID: [Movimento]] {
        var despesas = FetchDescriptor<Despesa>(predicate: #Predicate { $0.conta != nil })
        despesas.relationshipKeyPathsForPrefetching = [\.conta]
        
        var receitas = FetchDescriptor<Receita>(predicate: #Predicate { $0.conta != nil })
        receitas.relationshipKeyPathsForPrefetching = [\.conta]
        
        var porConta: [UUID: [Movimento]] = [:]
        
        for despesa in try contexto.fetch(despesas) {
            if let id = despesa.conta?.id {
                porConta[id, default: []].append(Movimento(despesa))
            }
        }
        
        for receita in try contexto.fetch(receitas) {
            if let id = receita.conta?.id {
                porConta[id, default: []].append(Movimento(receita))
            }
        }
        
        for transferencia in try contexto.fetch(FetchDescriptor<Transferencia>()) {
            porConta[transferencia.origemID, default: []].append(transferencia.saida)
            porConta[transferencia.destinoID, default: []].append(transferencia.entrada)
        }
        
        return porConta
    }
    
    /// O saldo de uma conta no mês, com o transporte do mês anterior.
    @MainActor
    static func ler(_ conta: Conta, mes: Mes, em contexto: ModelContext) throws -> SaldoMensalDaConta {
        SaldoMensalDaConta(mes: mes,
                           inicial: conta.saldoInicial,
                           movimentos: try movimentos(da: conta, em: contexto))
    }
    
    /// O saldo registrado até agora: o que o ajuste compara com o saldo real.
    @MainActor
    static func saldoAgora(_ conta: Conta, agora: Date = .now, em contexto: ModelContext) throws -> Decimal {
        saldo(em: agora,
              inicial: conta.saldoInicial,
              movimentos: try movimentos(da: conta, em: contexto))
    }
}
