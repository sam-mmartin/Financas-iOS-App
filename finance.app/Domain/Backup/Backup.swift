//
//  Backup.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation

/// A cópia completa do banco, em JSON. Leva o que o CSV não leva: as relações
/// (pelos ids), os lembretes, as recorrências, as contas, as transferências e as
/// categorias com ícone e orçamento. Só tipos de valor: a conversão de e para os
/// modelos fica na Persistence.
nonisolated struct Backup: Codable, Equatable, Sendable {
    /// 3: transferências entre contas.
    /// 2: contas, e a conta de despesas, receitas e recorrências.
    /// As versões anteriores continuam sendo lidas: o que elas não têm vem vazio.
    static let versaoAtual = 3
    
    var versao = Backup.versaoAtual
    var geradaEm: Date
    var categorias: [CategoriaSalva] = []
    var contas: [ContaSalva] = []
    var recorrencias: [RecorrenciaSalva] = []
    var despesas: [DespesaSalva] = []
    var receitas: [ReceitaSalva] = []
    var transferencias: [TransferenciaSalva] = []
    
    nonisolated enum CodingKeys: String, CodingKey {
        case versao, geradaEm, categorias, contas, recorrencias, despesas, receitas, transferencias
    }
    
    nonisolated struct CategoriaSalva: Codable, Equatable, Sendable {
        var id: UUID
        var nome: String
        var icone: String
        var orcamentoMensal: ValorSalvo?
    }
    
    nonisolated struct ContaSalva: Codable, Equatable, Sendable {
        var id: UUID
        var nome: String
        /// Como está no banco, mesmo desconhecido (aparece como "Outra").
        var tipo: String
        /// Pode ser negativo (cheque especial).
        var saldoInicial: ValorSalvo
    }
    
    nonisolated struct RecorrenciaSalva: Codable, Equatable, Sendable {
        var id: UUID
        var descricao: String
        var valor: ValorSalvo
        var formaPagamento: String
        var diaDoMes: Int
        var inicio: Date
        var fim: Date?
        var ultimoMesGerado: Date?
        var categoria: UUID?
        var conta: UUID?
    }
    
    nonisolated struct DespesaSalva: Codable, Equatable, Sendable {
        var id: UUID
        var descricao: String
        var valor: ValorSalvo
        var data: Date
        var formaPagamento: String
        var dataPagamento: Date?
        var lembrete: Date?
        var local: Local?
        var categoria: UUID?
        var recorrencia: UUID?
        var conta: UUID?
    }
    
    nonisolated struct ReceitaSalva: Codable, Equatable, Sendable {
        var id: UUID
        var descricao: String
        var valor: ValorSalvo
        var data: Date
        var origem: String
        var dataRecebimento: Date?
        var conta: UUID?
    }
    
    nonisolated struct TransferenciaSalva: Codable, Equatable, Sendable {
        var id: UUID
        var data: Date
        var valor: ValorSalvo
        /// Ids de contas do próprio arquivo.
        var origem: UUID
        var destino: UUID
        var observacao: String
    }
}

/// Dinheiro gravado como texto ("230.5"). Em alguns decodificadores, um número
/// no JSON passa por `Double` e pode perder centavos; texto volta exato.
nonisolated struct ValorSalvo: Codable, Hashable, Sendable {
    let decimal: Decimal
    
    init(_ decimal: Decimal) {
        self.decimal = decimal
    }
    
    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let texto = try container.decode(String.self)
        
        // Só o formato que a própria cópia grava: ponto decimal, sem milhar nem símbolo,
        // no máximo dois centavos.
        guard texto.wholeMatch(of: #/-?[0-9]+(\.[0-9]{1,2})?/#) != nil,
              let valor = Decimal(string: texto, locale: Locale(identifier: "en_US_POSIX")) else {
            throw DecodingError.dataCorruptedError(in: container,
                                                   debugDescription: "Valor inválido: \(texto)")
        }
        
        decimal = valor
    }
    
    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode("\(decimal)")
    }
}

nonisolated extension Backup {
    /// A versão é lida primeiro: um arquivo de versão mais nova é recusado com uma
    /// mensagem clara, mesmo que o resto do formato tenha mudado. Contas e
    /// transferências são opcionais porque as versões anteriores não as têm.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let versao = try container.decode(Int.self, forKey: .versao)
        
        guard versao <= Backup.versaoAtual else {
            throw Erro.versaoMaisNova(versao)
        }
        
        self.init(versao: versao,
                  geradaEm: try container.decode(Date.self, forKey: .geradaEm),
                  categorias: try container.decode([CategoriaSalva].self, forKey: .categorias),
                  contas: try container.decodeIfPresent([ContaSalva].self, forKey: .contas) ?? [],
                  recorrencias: try container.decode([RecorrenciaSalva].self, forKey: .recorrencias),
                  despesas: try container.decode([DespesaSalva].self, forKey: .despesas),
                  receitas: try container.decode([ReceitaSalva].self, forKey: .receitas),
                  transferencias: try container.decodeIfPresent([TransferenciaSalva].self,
                                                                forKey: .transferencias) ?? [])
    }
}
