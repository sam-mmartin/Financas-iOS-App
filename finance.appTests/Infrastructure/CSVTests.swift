//
//  CSVTests.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@Suite struct CSVTests {
    @Test(arguments: [
        ("simples", "simples"),
        ("", ""),
        ("a,b", "\"a,b\""),
        ("diz \"oi\"", "\"diz \"\"oi\"\"\""),
        ("linha1\nlinha2", "\"linha1\nlinha2\""),
        ("linha1\r\nlinha2", "\"linha1\r\nlinha2\""),
        ("Açaí", "Açaí"),
    ])
    func escapaCampo(entrada: String, esperado: String) {
        #expect(CSV.campo(entrada) == esperado)
    }
    
    @Test func geraCabecalhoELinhasComCRLF() {
        let texto = CSV.gerar(cabecalho: ["a", "b"],
                              linhas: [["1", "x,y"], ["2", "z"]])
        #expect(texto == "a,b\r\n1,\"x,y\"\r\n2,z\r\n")
    }
    
    @Test func semLinhasGeraSoCabecalho() {
        #expect(CSV.gerar(cabecalho: ["a"], linhas: [[String]]()) == "a\r\n")
    }
    
    @Test(arguments: ["0.1", "1234.56", "10", "-3.5"])
    func valorUsaPontoSemMilhar(texto: String) {
        #expect(CSV.valor(d(texto)) == texto)
    }
    
    @Test func dataDas23h30NaoViraODia() throws {
        let fuso = try #require(TimeZone(identifier: "America/Sao_Paulo"))
        var calendario = Calendar(identifier: .gregorian)
        calendario.timeZone = fuso
        let data = try #require(calendario.date(
            from: DateComponents(year: 2026, month: 3, day: 15, hour: 23, minute: 30)))
        #expect(CSV.data(data, fuso: fuso) == "2026-03-15")
    }
    
    // MARK: - Proteção contra fórmulas
    
    @Test(arguments: ["=SOMA(A1:A9)", "+5", "-desconto", "@usuario", "\tx"])
    func textoQuePareceFormulaGanhaApostrofo(valor: String) {
        #expect(CSV.texto(valor) == "'" + valor)
    }
    
    @Test(arguments: ["Mercado", "", "Açaí", "1+1", "e-mail", "'abc"])
    func textoComumSaiComoEsta(valor: String) {
        #expect(CSV.texto(valor) == valor)
    }
    
    @Test func apostrofoSeguidoDeFormulaGanhaOutro() {
        #expect(CSV.texto("'=x") == "''=x")
        #expect(CSV.texto("''+x") == "'''+x")
    }
    
    @MainActor
    @Test func exportacaoProtegeSoOsTextos() throws {
        let container = try Banco.emMemoria()
        let contexto = container.mainContext
        let categoria = Categoria(nome: "+Extras")
        contexto.insert(categoria)
        
        let despesa = Despesa(descricao: "=HYPERLINK(\"x\")", valor: d("10"), data: dia(2026, 11, 3),
                              formaPagamento: .pix, categoria: categoria)
        despesa.local = Local(latitude: -23.55, longitude: -46.63, nome: "-Centro")
        contexto.insert(despesa)
        
        let fuso = try #require(TimeZone(identifier: "America/Sao_Paulo"))
        let linha = try #require(CSV.tabelaDespesas([despesa], fuso: fuso).linhas.first)
        
        #expect(linha[0] == "'=HYPERLINK(\"x\")")     // descrição
        #expect(linha[6] == "'+Extras")               // categoria
        #expect(linha[7] == "-23.55")                 // latitude: número, sem apóstrofo
        #expect(linha[8] == "-46.63")
        #expect(linha[9] == "'-Centro")               // nome do local
    }
    
    @Test(arguments: ["=SOMA(A1)", "-desconto", "@x", "'=x", "''+x", "'abc", "abc", "", "'"])
    func protegerEDesprotegerDevolveOTexto(valor: String) {
        #expect(CSV.semProtecao(CSV.texto(valor)) == valor)
    }
    
    @Test func apostrofoQueNaoProtegeNadaFica() {
        #expect(CSV.semProtecao("'abc") == "'abc")
        #expect(CSV.semProtecao("'") == "'")
    }
}

