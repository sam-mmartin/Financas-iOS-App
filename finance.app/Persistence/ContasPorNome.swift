//
//  ContasPorNome.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import SwiftData

/// Contas pelo nome (pela regra das categorias) e, quando o arquivo diz, pelo tipo.
/// O que não existe é criado uma vez e reaproveitado nas linhas seguintes.
@MainActor
struct ContasPorNome {
    private let contexto: ModelContext
    private var contas: [Conta]
    
    init(contexto: ModelContext) throws {
        self.contexto = contexto
        contas = try contexto.fetch(FetchDescriptor<Conta>(sortBy: [SortDescriptor(\.nome),
                                                                   SortDescriptor(\.tipoRaw)]))
    }
    
    /// Com tipo: a conta com esse nome e esse tipo. Sem tipo: a primeira com esse
    /// nome. Sem nenhuma, uma nova com saldo inicial zero (o CSV não leva saldo),
    /// do tipo que veio, ou conta corrente.
    mutating func obter(_ lida: Importacao.ContaLida?) -> Conta? {
        guard let lida else {
            return nil
        }
        
        let chave = NomeCategoria.chave(lida.nome)
        let existente = contas.first {
            NomeCategoria.chave($0.nome) == chave && (lida.tipo == nil || $0.tipoRaw == lida.tipo)
        }
        
        if let existente {
            return existente
        }
        
        let nova = Conta(nome: lida.nome, tipo: .corrente)
        
        if let tipo = lida.tipo {
            nova.tipoRaw = tipo                                 // como veio, mesmo desconhecido
        }
        
        contexto.insert(nova)
        contas.append(nova)
        
        return nova
    }
}
