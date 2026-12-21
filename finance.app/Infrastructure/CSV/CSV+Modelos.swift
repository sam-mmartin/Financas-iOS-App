//
//  CSV+Modelos.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation

extension CSV {
    /// Copia os campos dos modelos para texto. No MainActor, porque lê os @Model;
    /// gerar o CSV a partir da tabela pode acontecer fora dele.
    @MainActor
    static func tabelaDespesas(_ despesas: some Sequence<Despesa>, fuso: TimeZone = .current) -> Tabela {
        Tabela(cabecalho: ["descricao",
                           "valor",
                           "data",
                           "forma_pagamento",
                           "paga",
                           "data_pagamento",
                           "categoria",
                           "latitude",
                           "longitude",
                           "local",
                           "conta",
                           "conta_tipo"],
               linhas: despesas.map { despesa in [
                texto(despesa.descricao),
                valor(despesa.valor),
                data(despesa.data, fuso: fuso),
                despesa.formaPagamento.rawValue,
                despesa.paga ? "sim" : "nao",
                despesa.dataPagamento.map { data($0, fuso: fuso) } ?? "",
                texto(despesa.categoria?.nome ?? ""),
                despesa.latitude.map { "\($0)" } ?? "",
                despesa.longitude.map { "\($0)" } ?? "",
                texto(despesa.nomeDoLocal ?? ""),
                texto(despesa.conta?.nome ?? ""),
                despesa.conta?.tipoRaw ?? "",
               ]})
    }
    
    @MainActor
    static func tabelaReceitas(_ receitas: some Sequence<Receita>, fuso: TimeZone = .current) -> Tabela {
        Tabela(cabecalho: ["descricao",
                           "valor",
                           "data",
                           "origem",
                           "data_recebimento",
                           "conta",
                           "conta_tipo"],
               linhas: receitas.map { receita in [
                texto(receita.descricao),
                valor(receita.valor),
                data(receita.data, fuso: fuso),
                receita.origem.rawValue,
                receita.dataRecebimento.map { data($0, fuso: fuso) } ?? "",
                texto(receita.conta?.nome ?? ""),
                receita.conta?.tipoRaw ?? "",
               ]})
    }
}
