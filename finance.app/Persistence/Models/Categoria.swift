//
//  Categoria.swift
//  finance.app
//
//  Created by Samuel on 03/11/26.
//
import Foundation
import SwiftData

@Model
final class Categoria {
    var id: UUID = UUID()
    var nome: String = ""
    var icone: String = "tag"
    var orcamentoMensal: Decimal?
    
    @Relationship(deleteRule: .nullify, inverse: \Despesa.categoria)
    var despesas: [Despesa]? = []
    @Relationship(deleteRule: .nullify, inverse: \Recorrencia.categoria)
    var recorrencias: [Recorrencia]? = []
    
    init(nome: String, icone: String = "tag", orcamentoMensal: Decimal? = nil) {
        self.nome = nome
        self.icone = icone
        self.orcamentoMensal = orcamentoMensal
    }
}
