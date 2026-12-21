//
//  CSVLeituraTests.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Testing
@testable import finance_app

@Suite struct CSVLeituraTests {
    @Test func linhasComCRLF() throws {
        #expect(try CSV.ler("a,b\r\n1,2\r\n") == [["a", "b"], ["1", "2"]])
    }

    @Test func aceitaLFeCRSozinhos() throws {
        #expect(try CSV.ler("a\n1\r2") == [["a"], ["1"], ["2"]])
    }

    @Test func camposEntreAspas() throws {
        let texto = "\"x,y\",\"diz \"\"oi\"\"\",\"l1\r\nl2\"\r\n"
        #expect(try CSV.ler(texto) == [["x,y", "diz \"oi\"", "l1\r\nl2"]])
    }

    @Test func camposVaziosEUltimaLinhaSemQuebra() throws {
        #expect(try CSV.ler("a,,c\r\n,\"\",") == [["a", "", "c"], ["", "", ""]])
    }

    @Test func ignoraBOM() throws {
        #expect(try CSV.ler("\u{FEFF}a,b") == [["a", "b"]])
    }

    @Test func aspasNaoFechadasApontamOndeAbriram() {
        #expect(throws: CSV.ErroLeitura.aspasNaoFechadas(linha: 2)) {
            try CSV.ler("a\r\n\"b\r\nc")
        }
    }

    @Test func textoDepoisDasAspas() {
        #expect(throws: CSV.ErroLeitura.textoDepoisDasAspas(linha: 1)) {
            try CSV.ler("\"a\"b")
        }
    }

    @Test(arguments: ["simples", "", "a,b", "diz \"oi\"", "l1\nl2", "l1\r\nl2", "Açaí", " espaço "])
    func idaEVolta(campo: String) throws {
        let texto = CSV.gerar(cabecalho: ["x", "y"], linhas: [[campo, "fim"]])
        #expect(try CSV.ler(texto) == [["x", "y"], [campo, "fim"]])
    }
    
    // MARK: - Separador
    
    @Test func cabecalhoComPontoEVirgulaEhDoExcelEmPortugues() {
        #expect(CSV.detectarSeparador("descricao;valor;data\r\nCafé;8,50;03/11/2026\r\n") == ";")
    }
    
    @Test func cabecalhoDoAppUsaVirgula() {
        #expect(CSV.detectarSeparador("descricao,valor,data,forma_pagamento\r\n") == ",")
    }
    
    @Test func soOCabecalhoDecide() {
        // Vírgulas nos valores da segunda linha não mudam a escolha.
        #expect(CSV.detectarSeparador("descricao;valor\r\n\"a,b,c,d\";1\r\n") == ";")
    }
    
    @Test(arguments: ["descricao", "", "\u{FEFF}descricao"])
    func semSeparadorNoCabecalhoFicaAVirgula(texto: String) {
        #expect(CSV.detectarSeparador(texto) == ",")
    }
    
    @Test func leComPontoEVirgula() throws {
        let texto = "a;b\r\n\"x;y\";2\r\nMercado, centro;230,50\r\n"
        
        #expect(try CSV.ler(texto, separador: ";")
                == [["a", "b"], ["x;y", "2"], ["Mercado, centro", "230,50"]])
    }
    
    @Test func comPontoEVirgulaAVirgulaEhTextoComum() throws {
        #expect(try CSV.ler("1,5;2,5", separador: ";") == [["1,5", "2,5"]])
    }
}
