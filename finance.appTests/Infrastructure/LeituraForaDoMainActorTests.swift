//
//  LeituraForaDoMainActorTests.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation
import Testing
@testable import finance_app

/// Sem @MainActor de propósito: se a leitura voltar a ser isolada no MainActor,
/// estes testes param de compilar.
@Suite struct LeituraForaDoMainActorTests {
    let fuso = TimeZone(identifier: "America/Sao_Paulo")!

    @Test func importacaoLeForaDoMainActor() throws {
        let texto = "descricao,valor,data,forma_pagamento\r\nCafé,8,2026-11-04,pix\r\n"
        let lote = try Importacao.ler([("d.csv", texto)], fuso: fuso)

        #expect(lote.despesas.map(\.descricao) == ["Café"])
    }

    @Test func tabelaViraCSVForaDoMainActor() {
        let tabela = CSV.Tabela(cabecalho: ["a", "b"], linhas: [["1", "x,y"]])
        #expect(CSV.gerar(tabela) == "a,b\r\n1,\"x,y\"\r\n")
    }

    @Test func backupDecodificaForaDoMainActor() throws {
        let vazio = Backup(geradaEm: Date(timeIntervalSince1970: 0))
        #expect(try Backup.decodificar(Backup.codificar(vazio)) == vazio)
    }
}
