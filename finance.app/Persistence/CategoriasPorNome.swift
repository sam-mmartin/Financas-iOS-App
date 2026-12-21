//
//  CategoriasPorNome.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import SwiftData

/// Categorias pelo nome, com a mesma regra do formulário (`NomeCategoria.chave`):
/// a chave é calculada num lugar só, tanto para procurar quanto para guardar.
@MainActor
struct CategoriasPorNome {
    private let contexto: ModelContext
    private var porChave: [String: Categoria]
    
    init(contexto: ModelContext) throws {
        self.contexto = contexto
        porChave = Dictionary(try contexto.fetch(FetchDescriptor<Categoria>()).map {
            (NomeCategoria.chave($0.nome), $0)
        }, uniquingKeysWith: { primeira, _ in primeira })
    }
    
    /// A categoria existente com esse nome, ou uma nova com a grafia recebida.
    mutating func obter(_ nome: String?) -> Categoria? {
        guard let nome else {
            return nil
        }
        
        return obter(nome) {
            Categoria(nome: $0)
        }
    }
    
    mutating func obter(_ nome: String, criar: (String) -> Categoria) -> Categoria {
        let chave = NomeCategoria.chave(nome)
        
        if let existente = porChave[chave] {
            return existente
        }
        
        let nova = criar(nome)
        contexto.insert(nova)
        porChave[chave] = nova
        
        return nova
    }
}
