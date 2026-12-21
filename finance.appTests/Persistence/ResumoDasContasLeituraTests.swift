//
//  ResumoDasContasLeituraTests.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct ResumoDasContasLeituraTests {
    let container: ModelContainer
    let calendario = calendarioSaoPaulo()
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    @Test func leTodasAsContasNoMes() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente, saldoInicial: d("1000"))
        let reserva = Conta(nome: "Banco", tipo: .poupanca, saldoInicial: d("500"))
        contexto.insert(banco)
        contexto.insert(reserva)
        
        Despesa.registrar(descricao: "Luz", valor: d("120"), data: dia(2026, 11, 3), forma: .boleto,
                          dataPagamento: dia(2026, 11, 3), conta: banco, em: contexto)
        Despesa.registrar(descricao: "Seguro", valor: d("230.50"), data: dia(2026, 11, 5), forma: .debito,
                          dataPagamento: dia(2026, 11, 5), conta: reserva, em: contexto)
        try contexto.save()
        
        let novembro = Mes(contendo: dia(2026, 11, 15), calendario: calendario)
        let resumo = try ResumoDasContas.ler(mes: novembro, em: contexto)
        
        #expect(resumo.linhas.map(\.tipo) == [.corrente, .poupanca])   // nome e, no empate, o código do tipo
        #expect(resumo.disponivel == d("1149.50"))                     // 880 + 269,50
    }
    
    @Test func semContasNaoHaLinhas() throws {
        let novembro = Mes(contendo: dia(2026, 11, 15), calendario: calendario)
        #expect(try ResumoDasContas.ler(mes: novembro, em: contexto).linhas.isEmpty)
    }
}
