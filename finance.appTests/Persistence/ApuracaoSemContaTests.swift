//
//  ApuracaoSemContaTests.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct ApuracaoSemContaTests {
    @Test func deixaDeForaOsLancamentosComConta() throws {
        let container = try Banco.emMemoria()
        let contexto = container.mainContext
        let banco = Conta(nome: "Banco", tipo: .corrente)
        contexto.insert(banco)
        
        let feira = Despesa.registrar(descricao: "Feira", valor: d("80"), data: dia(2026, 11, 5), forma: .pix,
                                      dataPagamento: dia(2026, 11, 5), em: contexto)
        let luz = Despesa.registrar(descricao: "Luz", valor: d("120"), data: dia(2026, 11, 3), forma: .boleto,
                                    dataPagamento: dia(2026, 11, 3), conta: banco, em: contexto)
        let salario = Receita(descricao: "Salário", valor: d("3000"), data: dia(2026, 11, 5),
                              origem: .salario, dataRecebimento: dia(2026, 11, 5))
        let bico = Receita(descricao: "Bico", valor: d("200"), data: dia(2026, 11, 10), origem: .outra)
        contexto.insert(salario)
        contexto.insert(bico)
        salario.conta = banco
        try contexto.save()
        
        let apuracao = Apuracao.semConta(receitas: [salario, bico], despesas: [feira, luz])
        
        #expect(apuracao.totalReceitas == d("200"))
        #expect(apuracao.totalRecebido == 0)
        #expect(apuracao.totalDespesas == d("80"))
        #expect(apuracao.totalPago == d("80"))
    }
}
