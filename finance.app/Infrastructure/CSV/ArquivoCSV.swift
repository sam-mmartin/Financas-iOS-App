//
//  ArquivoCSV.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import CoreTransferable
import SwiftData
import UniformTypeIdentifiers

nonisolated struct ArquivoCSV: Transferable {
    enum Conteudo: Sendable {
        case despesas, receitas
    }
    
    let nome: String
    let conteudo: Conteudo
    let container: ModelContainer
    
    /// Lê o banco no MainActor e monta o texto fora dele, como o backup.
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .commaSeparatedText) { arquivo in
            let tabela = try await MainActor.run {
                try arquivo.tabela()
            }
            
            // Daqui em diante, fora do main thread: só texto.
            let texto = CSV.gerar(tabela)
            let url = URL.temporaryDirectory.appending(path: arquivo.nome)
            try Data(texto.utf8).write(to: url, options: .atomic)
            
            return SentTransferredFile(url)
        }
    }
    
    @MainActor
    private func tabela() throws -> CSV.Tabela {
        let contexto = container.mainContext

        switch conteudo {
        case .despesas:
            return CSV.tabelaDespesas(try contexto.fetch(Despesa.descritor(ordem: Despesa.cronologica)))
        case .receitas:
            return CSV.tabelaReceitas(try contexto.fetch(FetchDescriptor<Receita>(sortBy: Receita.cronologica)))
        }
    }
}
