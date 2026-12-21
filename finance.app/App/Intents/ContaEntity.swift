//
//  ContaEntity.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import AppIntents
import SwiftData

nonisolated struct ContaEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Conta"
    static let defaultQuery = ContaQuery()
    
    let id: UUID
    let nome: String
    let tipo: String
    let icone: String
    
    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(nome)",
                              subtitle: "\(tipo)",
                              image: .init(systemName: icone))
    }
}

nonisolated struct ContaQuery: EntityStringQuery {
    @MainActor
    func entities(for identifiers: [Entity.ID]) async throws -> [ContaEntity] {
        try Self.porIdentificadores(identifiers, em: Banco.compartilhado.mainContext)
    }
    
    @MainActor
    func entities(matching texto: String) async throws -> [ContaEntity] {
        try Self.porTexto(texto, em: Banco.compartilhado.mainContext)
    }
    
    @MainActor
    func suggestedEntities() async throws -> [ContaEntity] {
        try Self.todas(em: Banco.compartilhado.mainContext)
    }
    
    // MARK: - Consultas
    
    @MainActor
    static func porIdentificadores(_ ids: [UUID], em contexto: ModelContext) throws -> [ContaEntity] {
        try buscar(#Predicate<Conta> { ids.contains($0.id) }, em: contexto)
    }
    
    @MainActor
    static func porTexto(_ texto: String, em contexto: ModelContext) throws -> [ContaEntity] {
        guard let termo = Busca.termo(texto) else {
            return try todas(em: contexto)
        }
        
        return try buscar(#Predicate<Conta> { $0.nome.localizedStandardContains(termo) },
                          em: contexto)
    }
    
    @MainActor
    static func todas(em contexto: ModelContext) throws -> [ContaEntity] {
        try buscar(nil, em: contexto)
    }
    
    @MainActor
    private static func buscar(_ predicado: Predicate<Conta>?, em contexto: ModelContext) throws -> [ContaEntity] {
        try contexto.fetch(FetchDescriptor(predicate: predicado,
                                           sortBy: [SortDescriptor(\.nome), SortDescriptor(\.tipoRaw)]))
        .map {
            ContaEntity(id: $0.id,
                        nome: $0.nome,
                        tipo: $0.tipo.nome,
                        icone: $0.tipo.icone)
        }
    }
}
