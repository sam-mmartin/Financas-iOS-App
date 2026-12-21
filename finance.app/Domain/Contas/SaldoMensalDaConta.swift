//
//  SaldoMensalDaConta.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//  
import Foundation

/// O saldo de uma conta num mês, com transporte: a abertura é o fechamento do mês
/// anterior. O efetivado conta no mês em que o dinheiro entrou ou saiu
/// (recebimento ou pagamento); o pendente conta no previsto do mês em que vence
/// e segue nos meses seguintes enquanto não for efetivado.
nonisolated struct SaldoMensalDaConta: Equatable, Sendable {
    nonisolated struct Movimento: Equatable, Sendable {
        /// Positivo entra (receita); negativo sai (despesa).
        let valor: Decimal
        /// Quando o dinheiro entrou ou saiu. `nil` enquanto pendente.
        let efetivadoEm: Date?
        /// A data do lançamento: quando se espera que entre ou saia.
        let vencimento: Date
        
        static func despesa(_ valor: Decimal, vencimento: Date, pagaEm: Date?) -> Movimento {
            Movimento(valor: -valor, efetivadoEm: pagaEm, vencimento: vencimento)
        }
        
        static func receita(_ valor: Decimal, vencimento: Date, recebidaEm: Date?) -> Movimento {
            Movimento(valor: valor, efetivadoEm: recebidaEm, vencimento: vencimento)
        }
        
        /// Quando o movimento passa a contar no previsto: no vencimento, ou antes,
        /// se foi efetivado adiantado.
        var esperadoEm: Date {
            min(efetivadoEm ?? vencimento, vencimento)
        }
    }
    
    /// O fechamento do mês anterior: saldo inicial + tudo efetivado antes do mês.
    let abertura: Decimal
    /// O que foi efetivado dentro do mês.
    let entradas: Decimal
    let saidas: Decimal
    /// O fechamento do mês, com o pendente até o fim dele (do mês e atrasado).
    let previsto: Decimal
    
    /// O fechamento do mês com o que já foi efetivado.
    var atual: Decimal {
        abertura + entradas - saidas
    }
    
    /// O que ainda falta acontecer até o fim do mês: a receber menos a pagar.
    var pendente: Decimal {
        previsto - atual
    }
    
    init(mes: Mes, inicial: Decimal, movimentos: some Sequence<Movimento>) {
        var abertura = inicial
        var entradas: Decimal = 0
        var saidas: Decimal = 0
        var previsto = inicial
        
        for movimento in movimentos {
            if let quando = movimento.efetivadoEm {
                if quando < mes.inicio {
                    abertura += movimento.valor
                } else if quando < mes.fim {
                    if movimento.valor >= 0 {
                        entradas += movimento.valor
                    } else {
                        saidas -= movimento.valor
                    }
                }
            }
            
            if movimento.esperadoEm < mes.fim {
                previsto += movimento.valor
            }
        }
        
        self.abertura = abertura
        self.entradas = entradas
        self.saidas = saidas
        self.previsto = previsto
    }
    
    /// O saldo num instante: o inicial mais tudo o que foi efetivado até ele.
    /// É o número que deve bater com o extrato do banco ou com o dinheiro na carteira.
    static func saldo(em instante: Date, inicial: Decimal, movimentos: some Sequence<Movimento>) -> Decimal {
        movimentos.reduce(inicial) { soma, movimento in
            guard let quando = movimento.efetivadoEm, quando <= instante else {
                return soma
            }
            
            return soma + movimento.valor
        }
    }
}
