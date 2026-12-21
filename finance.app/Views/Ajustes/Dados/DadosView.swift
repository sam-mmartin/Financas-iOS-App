//
//  DadosView.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import OSLog

struct DadosView: View {
    @Environment(\.modelContext) private var context
    @Query(DadosView.primeiro(Despesa.self)) private var algumaDespesa: [Despesa]
    @Query(DadosView.primeiro(Receita.self)) private var algumaReceita: [Receita]
    @Query(DadosView.primeiro(Recorrencia.self)) private var algumaRecorrencia: [Recorrencia]
    @Query(DadosView.primeiro(Categoria.self)) private var algumaCategoria: [Categoria]
    @Query(DadosView.primeiro(Conta.self)) private var algumaConta: [Conta]
    @Query(DadosView.primeiro(Transferencia.self)) private var algumaTransferencia: [Transferencia]
    
    @State private var tipoImportacao = TipoImportacao.backup
    @State private var aviso: Aviso?
    @State private var arquivoDeViagem: ArquivoRecebido?
    @State private var escolhendoArquivos = false
    @State private var importando = false
    @State private var problemaBackup: String?
    /// Muda para refazer a conferência do backup (depois de uma importação).
    @State private var conferencias = 0
    
    /// Um seletor de arquivos só: dois `.fileImporter` na mesma view não funcionam juntos.
    private enum TipoImportacao {
        case backup, planilhas, viagem
    }
    
    private struct Aviso {
        let titulo: String
        let texto: String
    }
    
    /// Pelas consultas da tela, para os botões acompanharem o banco.
    /// A regra é a mesma que as gravações aplicam (`ConteudoDoBanco.ler`).
    private var conteudo: ConteudoDoBanco {
        ConteudoDoBanco(temDespesas: !algumaDespesa.isEmpty,
                        temReceitas: !algumaReceita.isEmpty,
                        temRecorrencias: !algumaRecorrencia.isEmpty,
                        temCategorias: !algumaCategoria.isEmpty,
                        temContas: !algumaConta.isEmpty,
                        temTransferencias: !algumaTransferencia.isEmpty)
    }
    
    private var tiposPermitidos: [UTType] {
        switch tipoImportacao {
        case .backup: [.json]
        case .planilhas: [.commaSeparatedText]
        case .viagem: [.despesasViagem]
        }
    }
    
    var body: some View {
        let hoje = CSV.data(.now, fuso: .current)
        
        ListaAgrupada {
            if let problemaBackup {
                Section {
                    Label(problemaBackup, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.orange)
                } header: {
                    Text("Atenção")
                } footer: {
                    Text("O backup ainda pode ser exportado, mas a importação dele vai recusar esse item. Corrija o lançamento antes de exportar.")
                }
            }
            
            Section {
                ShareLink(
                    item: ArquivoBackup(nome: "financas-backup-\(hoje).json",
                                        container: context.container),
                    preview: SharePreview("Backup \(hoje)")) {
                        Label("Exportar backup", systemImage: "square.and.arrow.up")
                    }
                    .disabled(!conteudo.temOQueGuardarNoBackup)
                
                ShareLink(
                    items: [
                        ArquivoCSV(nome: "despesas-\(hoje).csv",
                                   conteudo: .despesas,
                                   container: context.container),
                        ArquivoCSV(nome: "receitas-\(hoje).csv",
                                   conteudo: .receitas,
                                   container: context.container),
                    ],
                    preview: { arquivo in SharePreview(arquivo.nome) }
                ) {
                    Label("Exportar planilhas (CSV)", systemImage: "tablecells")
                }
                .disabled(!conteudo.temOQueGuardarNasPlanilhas)
            } header: {
                Text("Exportar")
            } footer: {
                Text("O backup leva tudo: contas, transferências, categorias, recorrências, lembretes e locais. As planilhas levam despesas e receitas, para abrir fora do app.")
            }
            
            Section {
                Button("Importar backup...", systemImage: "square.and.arrow.down") {
                    tipoImportacao = .backup
                    escolhendoArquivos = true
                }
                .disabled(!conteudo.aceitaImportacao || importando)
                
                Button("Importar planilhas (CSV)...", systemImage: "tablecells.badge.ellipsis") {
                    tipoImportacao = .planilhas
                    escolhendoArquivos = true
                }
                .disabled(!conteudo.aceitaImportacao || importando)
                
                if importando {
                    HStack {
                        ProgressView()
                        Text("Importando...")
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("Importar")
            } footer: {
                Text("A importação só funciona sem lançamentos, recorrências nem transferências, para não duplicar nada. Contas e categorias podem existir: são reaproveitadas pelo nome.")
            }
            
#if os(iOS)
            Section {
                Button("Importar despesas de viagem...",
                       systemImage: "suitcase") {
                    tipoImportacao = .viagem
                    escolhendoArquivos = true
                }
                       .disabled(importando)
            } header: {
                Text("Viagens")
            } footer: {
                Text("Arquivos enviados pelo Travel Manager. Funciona com o app em uso: despesas já importadas não são duplicadas.")
            }
#endif
        }
        .navigationTitle("Dados")
        .onAppear {
            ArquivosTemporarios.limpar()
        }
        .task(id: conferencias) {
            let problema = await Backup.problemaParaRestaurarEmPartes(em: context)
            
            guard !Task.isCancelled else {
                return
            }
            
            problemaBackup = problema
        }
        .fileImporter(
            isPresented: $escolhendoArquivos,
            allowedContentTypes: tiposPermitidos,
            allowsMultipleSelection: tipoImportacao == .planilhas
        ) { resultado in
            switch tipoImportacao {
            case .backup: importarBackup(resultado)
            case .planilhas: importarPlanilhas(resultado)
            case .viagem: abrirArquivoDeViagem(resultado)
            }
        }
        .sheet(item: $arquivoDeViagem, onDismiss: conferirBackup) { arquivo in
            ImportarViagemView(url: arquivo.url,
                               apagarArquivo: false)
        }
        .alert(aviso?.titulo ?? "",
               isPresented: Binding(get: { aviso != nil },
                                    set: { if !$0 { aviso = nil } }),
               presenting: aviso) { _ in
            Button("OK") {}
        } message: { aviso in
            Text(aviso.texto)
        }
    }
    
    // MARK: - Conferência
    
    /// Refaz a conferência do backup, em segundo plano na tela (`task(id:)`).
    private func conferirBackup() {
        conferencias += 1
    }
    
    // MARK: - Backup
    
    private func importarBackup(_ resultado: Result<[URL], Error>) {
        let contexto = context
        
        Task {
            importando = true
            defer { importando = false }
            
            do {
                guard let url = try resultado.get().first else {
                    return
                }
                
                let backup = try await Self.lerBackup(url)
                let total = try backup.gravar(em: contexto)
                var texto = "\(total.despesas) despesas, \(total.receitas) receitas e \(total.transferencias) transferências, com contas, categorias, recorrências e lembretes."
                
                // Os meses de recorrência desde a exportação. Se falhar, o backup continua
                // importado; a geração tenta de novo na próxima abertura do app.
                do {
                    _ = try GeracaoRecorrente.gerarPendentes(em: contexto)
                } catch {
                    Logger.recorrencias.error("Geração depois de importar o backup falhou: \(error, privacy: .public)")
                    texto += "\n\nOs lançamentos recorrentes desde a exportação não foram criados agora; o app tenta de novo na próxima vez que for aberto. (\(error.localizedDescription))"
                }
                
                aviso = Aviso(titulo: "Backup importado", texto: texto)
                conferirBackup()
                
                await Sincronizador.compartilhado.agendarPedindoPermissao(contexto: contexto)
            } catch {
                aviso = Aviso(titulo: "Nada foi importado",
                              texto: error.localizedDescription)
            }
        }
    }
    
    
    /// Ler o arquivo e decodificar o JSON: fora do main thread.
    @concurrent
    nonisolated private static func lerBackup(_ url: URL) async throws -> Backup {
        let acessou = url.startAccessingSecurityScopedResource()
        
        defer {
            if acessou {
                url.stopAccessingSecurityScopedResource()
            }
        }
        
        return try Backup.decodificar(Data(contentsOf: url))
    }
    
    // MARK: - Planilhas (CSV)
    
    private func importarPlanilhas(_ resultado: Result<[URL], Error>) {
        let contexto = context
        
        Task {
            importando = true
            defer { importando = false }
            
            do {
                let lote = try await Self.lerPlanilhas(try resultado.get())
                let total = try Importacao.gravar(lote, em: contexto)
                
                aviso = Aviso(titulo: "Importação concluída",
                              texto: "\(total.despesas) despesas e \(total.receitas) receitas.")
                conferirBackup()
                
                // As despesas importadas ganham o lembrete padrão; as a pagar passam a avisar.
                await Sincronizador.compartilhado.agendarPedindoPermissao(contexto: contexto)
            } catch {
                aviso = Aviso(titulo: "Nada foi importado",
                              texto: error.localizedDescription)
            }
        }
    }
    
    /// Ler os arquivos, interpretar o CSV e validar: fora do main thread.
    @concurrent
    nonisolated private static func lerPlanilhas(_ urls: [URL]) async throws -> Importacao.Lote {
        let arquivos = try urls.map { url -> (nome: String, texto: String) in
            let acessou = url.startAccessingSecurityScopedResource()
            
            defer {
                if acessou {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            
            let nome = url.lastPathComponent
            
            return (nome, try Importacao.texto(de: Data(contentsOf: url), arquivo: nome))
        }
        
        return try Importacao.ler(arquivos)
    }
    
    private static func primeiro<T: PersistentModel>(_ tipo: T.Type) -> FetchDescriptor<T> {
        var descriptor = FetchDescriptor<T>()
        descriptor.fetchLimit = 1
        
        return descriptor
    }
    
    // MARK: - Viagens
    
    private func abrirArquivoDeViagem(_ resultado: Result<[URL], Error>) {
        switch resultado {
        case .success(let urls):
            if let url = urls.first {
                arquivoDeViagem = ArquivoRecebido(url: url)
            }
        case .failure(let erro):
            aviso = Aviso(titulo: "Nada foi importado",
                          texto: erro.localizedDescription)
        }
    }
}

#Preview(traits: .dadosExemplo) {
    NavigationStack {
        DadosView()
    }
}

#Preview("Com problema no backup") {
    let container = try! Banco.emMemoria()
    container.mainContext.insert(Despesa(descricao: "", valor: 10, data: .now, formaPagamento: .pix))
    
    return NavigationStack {
        DadosView()
    }
    .modelContainer(container)
}
