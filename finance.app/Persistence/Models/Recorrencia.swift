//
//  Recorrencia.swift
//  finance.app
//
//  Created by Samuel on 03/11/26.
//
import Foundation
import SwiftData

@Model
final class Recorrencia {
    var id: UUID = UUID()
    var descricao: String = ""
    var valor: Decimal = 0
    var formaPagamentoRaw: String = "pix"
    var diaDoMes: Int = 1
    var inicio: Date = Date.now
    var fim: Date?
    var ultimoMesGerado: Date?
    var categoria: Categoria?
    var conta: Conta?
    
    @Relationship(deleteRule: .nullify, inverse: \Despesa.recorrencia)
    var lancamentos: [Despesa]? = []
    
    init(descricao: String, valor: Decimal, formaPagamento: FormaPagamento,
         diaDoMes: Int, inicio: Date, categoria: Categoria? = nil) {
        self.descricao = descricao
        self.valor = valor
        self.formaPagamentoRaw = formaPagamento.rawValue
        self.diaDoMes = diaDoMes
        self.inicio = inicio
        self.categoria = categoria
    }
}

extension Recorrencia {
    var formaPagamento: FormaPagamento {
        get { FormaPagamento(rawValue: formaPagamentoRaw) ?? .outro }
        set { formaPagamentoRaw = newValue.rawValue }
    }
    
    /// Um lugar só para a pergunta "está encerrada?": lista e formulário usam este.
    @MainActor
    func situacao(hoje: Date = .now, calendario: Calendar = .current) -> AgendaRecorrencia.Situacao {
        AgendaRecorrencia.situacao(inicio: inicio,
                                   fim: fim,
                                   ultimoGerado: ultimoMesGerado,
                                   hoje: hoje,
                                   calendario: calendario)
    }
    
    @MainActor
    func encerrar(calendario: Calendar = .current) {
        fim = AgendaRecorrencia.fimAoEncerrar(inicio: inicio,
                                              ultimoGerado: ultimoMesGerado,
                                              calendario: calendario)
    }
    
    @MainActor
    func lancamentoPendente(em mes: Mes, hoje: Date, calendario: Calendar) -> Bool {
        AgendaRecorrencia.mesesPendentes(inicio: max(inicio, AgendaRecorrencia.inicioMaisAntigo(hoje: hoje,
                                                                                                calendario: calendario)),
                                         fim: fim,
                                         ultimoGerado: ultimoMesGerado,
                                         hoje: hoje,
                                         calendario: calendario)
        .contains {
            $0.inicio == mes.inicio
        }
    }
}
