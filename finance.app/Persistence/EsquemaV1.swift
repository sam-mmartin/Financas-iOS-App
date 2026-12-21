//
//  EsquemaV1.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import SwiftData

/// O banco como era até a chegada das contas. CONGELADO: é a descrição do que está
/// gravado nos aparelhos de quem ainda não migrou. Não mude nada aqui; mudanças
/// vão para uma versão nova.
nonisolated enum EsquemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }
    static var models: [any PersistentModel.Type] {
        [Despesa.self, Receita.self, Categoria.self, Recorrencia.self]
    }
    
    @Model
    final class Despesa {
        #Index<Despesa>([\.data], [\.dataPagamento, \.lembrete])
        var id: UUID = UUID()
        var descricao: String = ""
        var valor: Decimal = 0
        var data: Date = Date.now
        var formaPagamentoRaw: String = "pix"
        var dataPagamento: Date?
        var lembrete: Date?
        var latitude: Double?
        var longitude: Double?
        var nomeDoLocal: String?
        var categoria: Categoria?
        var recorrencia: Recorrencia?
        
        init(descricao: String, valor: Decimal, data: Date) {
            self.descricao = descricao
            self.valor = valor
            self.data = data
        }
    }
    
    @Model
    final class Receita {
        #Index<Receita>([\.data])
        var id: UUID = UUID()
        var descricao: String = ""
        var valor: Decimal = 0
        var data: Date = Date.now
        var origemRaw: String = "salario"
        var dataRecebimento: Date?
        
        init(descricao: String, valor: Decimal, data: Date) {
            self.descricao = descricao
            self.valor = valor
            self.data = data
        }
    }
    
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
        
        init(nome: String) {
            self.nome = nome
        }
    }
    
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
        
        @Relationship(deleteRule: .nullify, inverse: \Despesa.recorrencia)
        var lancamentos: [Despesa]? = []
        
        init(descricao: String, valor: Decimal, diaDoMes: Int, inicio: Date) {
            self.descricao = descricao
            self.valor = valor
            self.diaDoMes = diaDoMes
            self.inicio = inicio
        }
    }
}
