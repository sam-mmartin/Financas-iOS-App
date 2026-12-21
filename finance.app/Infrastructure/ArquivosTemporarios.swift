//
//  ArquivosTemporarios.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation

nonisolated enum ArquivosTemporarios {
    static let prefixos = ["financas-backup-", "despesas-", "receitas-"]
    
    /// Onde ficam os arquivos de viagem recebidos enquanto a importação não termina.
    static let pastaRecebidos = URL.temporaryDirectory.appending(path: "RecebidosViagem",
                                                                 directoryHint: .isDirectory)

    /// Tira o arquivo da Inbox assim que ele chega: dali em diante, só a importação mexe nele.
    /// O UUID no nome evita colisão quando o mesmo arquivo é aberto duas vezes.
    static func guardarRecebido(_ url: URL, em pasta: URL = pastaRecebidos) throws -> URL {
        let gerenciador = FileManager.default
        try gerenciador.createDirectory(at: pasta, withIntermediateDirectories: true)

        let destino = pasta.appending(path: "\(UUID().uuidString)-\(url.lastPathComponent)")
        try gerenciador.moveItem(at: url, to: destino)
        return destino
    }
    
    /// Apaga as exportações do app que ficaram na pasta temporária.
    static func limpar(pasta: URL = .temporaryDirectory,
                       antesDe limite: Date = .now.addingTimeInterval(-3600)) {
        let gerenciador = FileManager.default
        let arquivos = (
            try? gerenciador.contentsOfDirectory(at: pasta,
                                                 includingPropertiesForKeys:[
                                                    .contentModificationDateKey
                                                 ])
        ) ?? []
        
        for arquivo in arquivos where prefixos.contains(where: { arquivo.lastPathComponent.hasPrefix($0) }) {
            let alterado = (try? arquivo.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
            
            if (alterado ?? .distantPast) < limite {
                try? gerenciador.removeItem(at: arquivo)
            }
        }
    }
    
    static func limparInbox(pasta: URL = .documentsDirectory.appending(path: "Inbox"),
                            antesDe limite: Date = .now.addingTimeInterval(-86_400)) {
        let gerenciador = FileManager.default
        let arquivos = (try? gerenciador.contentsOfDirectory(
            at: pasta,
            includingPropertiesForKeys: [.addedToDirectoryDateKey, .creationDateKey, .contentModificationDateKey]
        )) ?? []

        for arquivo in arquivos where (dataDeChegada(arquivo) ?? .distantPast) < limite {
            try? gerenciador.removeItem(at: arquivo)
        }
    }
    
    /// Quando o arquivo entrou na pasta. A data de modificação não serve: a cópia
    /// que o iOS põe na Inbox pode manter a do arquivo original.
    static func dataDeChegada(_ arquivo: URL) -> Date? {
        let valores = try? arquivo.resourceValues(forKeys: [.addedToDirectoryDateKey,
                                                            .creationDateKey,
                                                            .contentModificationDateKey])
        return valores?.addedToDirectoryDate ?? valores?.creationDate ?? valores?.contentModificationDate
    }
}
