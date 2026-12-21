//
//  Conta.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import SwiftData

@Model
final class Conta {
    var id: UUID = UUID()
    var nome: String = ""
    var tipoRaw: String = TipoConta.corrente.rawValue
    var saldoInicial: Decimal = 0
    
    /// Excluir a conta deixa os lançamentos e as recorrências dela sem conta.
    @Relationship(deleteRule: .nullify, inverse: \Despesa.conta)
    var despesas: [Despesa]? = []
    @Relationship(deleteRule: .nullify, inverse: \Receita.conta)
    var receitas: [Receita]? = []
    @Relationship(deleteRule: .nullify, inverse: \Recorrencia.conta)
    var recorrencias: [Recorrencia]? = []
    
    init(nome: String, tipo: TipoConta, saldoInicial: Decimal = 0) {
        self.nome = nome
        self.tipoRaw = tipo.rawValue
        self.saldoInicial = saldoInicial
    }
}

extension Conta {
    var tipo: TipoConta {
        get { TipoConta(rawValue: tipoRaw) ?? .outra }
        set { tipoRaw = newValue.rawValue }
    }
}
