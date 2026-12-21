//
//  Banco.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation
import SwiftData

/// V2: contas, e a conta (opcional) em despesas, receitas e recorrências.
///
/// A V2 usa os modelos vivos, como a V3 (que só acrescenta `Transferencia`).
/// Se uma versão futura mudar Despesa, Receita, Categoria, Recorrencia ou Conta,
/// congele antes a V2 em cópias aninhadas, como foi feito na `EsquemaV1`.
nonisolated enum EsquemaV2: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(2, 0, 0) }
    static var models: [any PersistentModel.Type] {
        [Despesa.self, Receita.self, Categoria.self, Recorrencia.self, Conta.self]
    }
}

/// V3: transferências entre contas. Os outros modelos são os mesmos da V2.
nonisolated enum EsquemaV3: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(3, 0, 0) }
    static var models: [any PersistentModel.Type] {
        [Despesa.self, Receita.self, Categoria.self, Recorrencia.self, Conta.self, Transferencia.self]
    }
}

nonisolated enum PlanoDeMigracao: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [EsquemaV1.self, EsquemaV2.self, EsquemaV3.self]
    }
    
    static var stages: [MigrationStage] {
        [v1ParaV2, v2ParaV3]
    }
    
    /// Só acrescenta: a tabela de contas e a conta (vazia) nos lançamentos.
    static var v1ParaV2: MigrationStage {
        .lightweight(fromVersion: EsquemaV1.self, toVersion: EsquemaV2.self)
    }
    
    /// Só acrescenta a tabela de transferências.
    static var v2ParaV3: MigrationStage {
        .lightweight(fromVersion: EsquemaV2.self, toVersion: EsquemaV3.self)
    }
}

enum Banco {
    static let grupo = "group.com.sam.finance-app"
    static var modelos: [any PersistentModel.Type] {
        EsquemaV3.models
    }
    
    /// Extensões (o widget) vivem num pacote .appex e nunca gravam.
    static var ehExtensao: Bool {
        Bundle.main.bundleURL.pathExtension == "appex"
    }
    
    static var configuracaoDoApp: ModelConfiguration {
        #if os(iOS)
        return ModelConfiguration(allowsSave: !ehExtensao,
                                  groupContainer: .identifier(grupo),
                                  cloudKitDatabase: .none)
        #else
        return ModelConfiguration(groupContainer: .none,
                                  cloudKitDatabase: .none)
        #endif
    }
    
    @MainActor
    static var compartilhado: ModelContainer {
        get throws {
            try abertura.get()
        }
    }
    
    @MainActor
    static private(set) var abertura: Result<ModelContainer, any Error> = Result {
        try abrir()
    }
    
    
    /// A regra da reabertura, sem banco: testável.
    static func resolver<Valor>(_ guardado: Result<Valor, any Error>,
                                abrir: () throws -> Valor) -> Result<Valor, any Error> {
        if case .success = guardado {
            return guardado
        }
        
        return Result { try abrir() }
    }
    
    @MainActor
    @discardableResult
    static func tentarDeNovo() -> Result<ModelContainer, any Error> {
        abertura = resolver(abertura) { try abrir() }
        return abertura
    }
    
    static func arquivos(de configuracao: ModelConfiguration = Banco.configuracaoDoApp) -> [URL] {
        let caminho = configuracao.url.path(percentEncoded: false)
        
        return [caminho, caminho + "-wal", caminho + "-shm"]
            .map { URL(filePath: $0) }
            .filter { FileManager.default.fileExists(atPath: $0.path(percentEncoded: false)) }
    }
    
    static var arquivosDoBanco: [URL] {
        arquivos()
    }
    
    /// Só com a abertura em falha: nenhum container está com os arquivos abertos.
    static func apagarArquivos(de configuracao: ModelConfiguration = Banco.configuracaoDoApp) throws {
        for arquivo in arquivos(de: configuracao) {
            try FileManager.default.removeItem(at: arquivo)
        }
    }
    
    static func abrir(configuracao: ModelConfiguration = Banco.configuracaoDoApp) throws -> ModelContainer {
        try ModelContainer(for: Schema(versionedSchema: EsquemaV3.self),
                           migrationPlan: PlanoDeMigracao.self,
                           configurations: configuracao)
    }
    
    static func emMemoria() throws -> ModelContainer {
        try abrir(configuracao: ModelConfiguration(isStoredInMemoryOnly: true,
                                                   cloudKitDatabase: .none))
    }
}
