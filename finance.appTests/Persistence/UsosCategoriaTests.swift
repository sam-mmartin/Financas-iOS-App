//
//  UsosCategoriaTests.swift
//  finance.app
//
//  Created by Samuel on 12/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct UsosCategoriaTests {
    let container: ModelContainer
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    @Test func contaSoAsDespesasERecorrenciasDaCategoria() throws {
        let mercado = Categoria(nome: "Mercado")
        let lazer = Categoria(nome: "Lazer")
        contexto.insert(mercado)
        contexto.insert(lazer)
        
        for (descricao, categoria) in [("Feira", mercado), ("Padaria", mercado), ("Cinema", lazer)] {
            contexto.insert(Despesa(descricao: descricao, valor: d("10"), data: dia(2026, 11, 4),
                                    formaPagamento: .pix, categoria: categoria))
        }
        contexto.insert(Recorrencia(descricao: "Clube", valor: d("90"), formaPagamento: .pix,
                                    diaDoMes: 10, inicio: dia(2026, 11, 10), categoria: mercado))
        try contexto.save()
        
        #expect(try mercado.usos(em: contexto) == UsosCategoria(despesas: 2, recorrencias: 1))
        #expect(try lazer.usos(em: contexto) == UsosCategoria(despesas: 1, recorrencias: 0))
    }
    
    @Test func avisoDizOQueFicaSemCategoria() {
        #expect(UsosCategoria(despesas: 2, recorrencias: 1).aviso
                == "2 despesa(s) e 1 recorrência(s) ficarão sem categoria.")
        #expect(UsosCategoria(despesas: 0, recorrencias: 3).aviso
                == "3 recorrência(s) ficarão sem categoria.")
        #expect(UsosCategoria(despesas: 0, recorrencias: 0).aviso
                == "Nenhuma despesa ou recorrência usa esta categoria.")
    }
}
