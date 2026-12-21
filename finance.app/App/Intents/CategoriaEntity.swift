//
//  CategoriaEntity.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import AppIntents
import SwiftData

nonisolated struct CategoriaEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Categoria"
    static let defaultQuery = CategoriaQuery()
    
    let id: UUID
    let nome: String
    let icone: String
    
    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(nome)",
                              image: .init(systemName: icone))
    }
}

nonisolated struct CategoriaQuery: EntityStringQuery {
    @MainActor
    func entities(for identifiers: [Entity.ID]) async throws -> [CategoriaEntity] {
        try Self.porIdentificadores(identifiers, em: Banco.compartilhado.mainContext)
    }
    
    @MainActor
    func entities(matching texto: String) async throws -> [CategoriaEntity] {
        try Self.porTexto(texto, em: Banco.compartilhado.mainContext)
    }
    
    @MainActor
    func suggestedEntities() async throws -> [CategoriaEntity] {
        try Self.todas(em: Banco.compartilhado.mainContext)
    }
    
    // MARK: - Consultas
    
    @MainActor
    static func porIdentificadores(_ ids: [UUID], em contexto: ModelContext) throws -> [CategoriaEntity] {
        try buscar(#Predicate<Categoria> { ids.contains($0.id) },
                   em: contexto)
    }
    
    @MainActor
    static func porTexto(_ texto: String, em contexto: ModelContext) throws -> [CategoriaEntity] {
        guard let termo = Busca.termo(texto) else {
            return try todas(em: contexto)
        }
        
        return try buscar(#Predicate<Categoria> { $0.nome.localizedStandardContains(termo) },
                          em: contexto)
    }
    
    @MainActor
    static func todas(em contexto: ModelContext) throws -> [CategoriaEntity] {
        try buscar(nil, em: contexto)
    }
    
    @MainActor
    private static func buscar(_ predicado: Predicate<Categoria>?, em contexto: ModelContext) throws -> [CategoriaEntity] {
        try contexto.fetch(FetchDescriptor(predicate: predicado,
                                           sortBy: [SortDescriptor(\.nome)]))
        .map {
            CategoriaEntity(id: $0.id,
                            nome: $0.nome,
                            icone: $0.icone)
        }
    }
}
