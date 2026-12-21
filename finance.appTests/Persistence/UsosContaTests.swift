//
//  UsosContaTests.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct UsosContaTests {
    let container: ModelContainer
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    @Test func contaSoOQueEhDaConta() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        let carteira = Conta(nome: "Carteira", tipo: .carteira)
        contexto.insert(banco)
        contexto.insert(carteira)
        
        Despesa.registrar(descricao: "Luz", valor: d("120"), data: dia(2026, 11, 3), forma: .boleto,
                          conta: banco, em: contexto)
        Despesa.registrar(descricao: "Água", valor: d("80"), data: dia(2026, 11, 4), forma: .boleto,
                          conta: banco, em: contexto)
        Despesa.registrar(descricao: "Café", valor: d("8"), data: dia(2026, 11, 5), forma: .dinheiro,
                          conta: carteira, em: contexto)
        
        let salario = Receita(descricao: "Salário", valor: d("7300"), data: dia(2026, 11, 5), origem: .salario)
        salario.conta = banco
        contexto.insert(salario)
        
        let aluguel = Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .pix,
                                  diaDoMes: 5, inicio: dia(2026, 11, 5))
        aluguel.conta = banco
        contexto.insert(aluguel)
        try contexto.save()
        
        #expect(try banco.usos(em: contexto) == UsosConta(despesas: 2, receitas: 1, recorrencias: 1))
        #expect(try carteira.usos(em: contexto) == UsosConta(despesas: 1, receitas: 0, recorrencias: 0))
    }
    
    @Test func avisoDizOQueFicaSemConta() {
        #expect(UsosConta(despesas: 2, receitas: 1, recorrencias: 1).aviso
                == "2 despesa(s), 1 receita(s) e 1 recorrência(s) ficarão sem conta.")
        #expect(UsosConta(despesas: 0, receitas: 3, recorrencias: 1).aviso
                == "3 receita(s) e 1 recorrência(s) ficarão sem conta.")
        #expect(UsosConta(despesas: 4, receitas: 0, recorrencias: 0).aviso
                == "4 despesa(s) ficarão sem conta.")
        #expect(UsosConta(despesas: 0, receitas: 0, recorrencias: 0).aviso
                == "Nenhum lançamento ou recorrência usa esta conta.")
    }
    
    @Test func excluirAContaDeixaOsLancamentosSemConta() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        contexto.insert(banco)
        let luz = Despesa.registrar(descricao: "Luz", valor: d("120"), data: dia(2026, 11, 3),
                                    forma: .boleto, conta: banco, em: contexto)
        try contexto.save()
        
        contexto.delete(banco)
        try contexto.save()
        
        #expect(luz.conta == nil)
        #expect(try contexto.fetchCount(FetchDescriptor<Despesa>()) == 1)    // a despesa continua
    }
}
