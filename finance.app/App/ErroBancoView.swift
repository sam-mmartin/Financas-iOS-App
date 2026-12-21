//
//  ErroBancoView.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import SwiftUI

struct ErroBancoView: View {
    let erro: any Error
    let aoTentarDeNovo: () -> Void
    let aoRecomecar: () -> Void
    
    @State private var erroAoApagar: String?
    /// Se a nova tentativa der certo, esta tela some; se continuar aqui, falhou.
    @State private var ultimaTentativa: Date?
    
    private var arquivos: [URL] {
        Banco.arquivosDoBanco
    }
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label("O app não conseguiu abrir os dados salvos. Nada foi apagado.",
                          systemImage: "exclamationmark.triangle")
                } footer: {
                    Text("Tente de novo primeiro. Se não resolver, exporte os arquivos do banco antes de apagar: eles servem para investigar o problema. Quem traz os dados de volta é o seu último backup, importado em Ajustes › Dados depois de recomeçar.")
                }
                Section {
                    Button("Tentar de novo", systemImage: "arrow.clockwise", action: tentarDeNovo)
                } footer: {
                    if let ultimaTentativa {
                        Text("Ainda não foi possível abrir (tentativa às \(ultimaTentativa.formatted(date: .omitted, time: .standard))). O detalhe do erro abaixo é o da última tentativa.")
                    } else {
                        Text("Se o problema foi passageiro, por exemplo pouco espaço livre no aparelho, os dados voltam sem apagar nada.")
                    }
                }
                
                Section("Arquivos do banco") {
                    if arquivos.isEmpty {
                        Text("Nenhum arquivo do banco foi encontrado.")
                            .foregroundStyle(.secondary)
                    } else {
                        ShareLink(items: arquivos) {
                            Label("Exportar arquivos do banco",
                                  systemImage: "square.and.arrow.up")
                        }
                        
                        ForEach(arquivos, id: \.self) { arquivo in
                            Text(arquivo.lastPathComponent)
                                .font(.footnote.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                
                Section {
                    BotaoConfirmado("Apagar os dados e recomeçar",
                                    pergunta: "Apagar todos os dados do app?",
                                    confirmar: "Apagar",
                                    mensagem: "Não dá para desfazer. Exporte os arquivos antes e tenha o backup à mão.",
                                    acao: recomecar)
                } footer: {
                    if let erroAoApagar {
                        Text(erroAoApagar)
                    }
                }
                
                Section("Detalhe do erro") {
                    Text(String(describing: erro))
                        .font(.footnote.monospaced())
                        .textSelection(.enabled)
                }
            }
            .navigationTitle("Dados indisponíveis")
        }
    }
    
    private func tentarDeNovo() {
        aoTentarDeNovo()
        ultimaTentativa = .now
    }
    
    private func recomecar() {
        do {
            // A base antes do banco: com um banco novo e a base antiga, a sincronização
            // entenderia que tudo foi excluído, e apagaria também a nuvem.
            try BaseDaSincronizacao.doApp.apagar()
            try Banco.apagarArquivos()
            aoRecomecar()
        } catch {
            erroAoApagar = "Não foi possível apagar: \(error.localizedDescription)"
        }
    }
}
