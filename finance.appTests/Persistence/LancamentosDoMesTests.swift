//
//  LancamentosDoMesTests.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct LancamentosDoMesTests {
    let container: ModelContainer
    let calendario = calendarioSaoPaulo()
    let hoje = dia(2026, 12, 2)                 // dezembro começou, o app ainda não abriu
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    private var dezembro: Mes { Mes(contendo: hoje, calendario: calendario) }
    
    private func ler() throws -> LancamentosDoMes {
        try LancamentosDoMes.ler(dezembro, em: contexto, hoje: hoje, calendario: calendario)
    }
    
    private func recorrencia(_ descricao: String, valor: String, conta: Conta?) {
        let nova = Recorrencia(descricao: descricao, valor: d(valor), formaPagamento: .pix,
                               diaDoMes: 5, inicio: dia(2026, 11, 5))
        nova.ultimoMesGerado = dia(2026, 11, 1)    // dezembro ainda não gerado
        contexto.insert(nova)
        nova.conta = conta
    }
    
    @Test func asDuasApuracoesSaemDaMesmaLeitura() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        contexto.insert(banco)
        
        Despesa.registrar(descricao: "Feira", valor: d("100"), data: dia(2026, 12, 3), forma: .pix,
                          em: contexto)                                                  // sem conta, a pagar
        Despesa.registrar(descricao: "Luz", valor: d("50"), data: dia(2026, 12, 1), forma: .boleto,
                          dataPagamento: dia(2026, 12, 1), conta: banco, em: contexto)   // com conta, paga
        let salario = Receita(descricao: "Salário", valor: d("1000"), data: dia(2026, 12, 1),
                              origem: .salario, dataRecebimento: dia(2026, 12, 1))
        contexto.insert(salario)
        salario.conta = banco
        recorrencia("Aluguel", valor: "990", conta: banco)
        recorrencia("Academia", valor: "200", conta: nil)
        try contexto.save()
        
        let lidos = try ler()
        let todos = lidos.apuracao()
        let semConta = lidos.apuracao(soSemConta: true)
        
        #expect(todos.totalDespesas == d("1340"))        // 100 + 50 + 990 + 200
        #expect(todos.totalAPagar == d("1290"))          // tudo menos a luz
        #expect(todos.totalReceitas == d("1000"))
        #expect(semConta.totalDespesas == d("300"))      // feira + academia
        #expect(semConta.totalReceitas == 0)
        #expect(lidos.aGerarNasContas == d("990"))
        #expect(!lidos.vazio())
        #expect(!lidos.vazio(soSemConta: true))
    }
    
    @Test func soComContaFicaVazioSemConta() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        contexto.insert(banco)
        Despesa.registrar(descricao: "Luz", valor: d("50"), data: dia(2026, 12, 1), forma: .boleto,
                          conta: banco, em: contexto)
        try contexto.save()
        
        let lidos = try ler()
        
        #expect(!lidos.vazio())
        #expect(lidos.vazio(soSemConta: true))
        #expect(lidos.aGerarNasContas == 0)
    }
    
    @Test func mesVazio() throws {
        let lidos = try ler()
        
        #expect(lidos.vazio())
        #expect(lidos.apuracao().totalDespesas == 0)
    }
}
