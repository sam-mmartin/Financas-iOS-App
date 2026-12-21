//
//  ImportarViagemView.swift
//  finance.app
//
//  Created by Samuel on 21/11/26.
//
import SwiftUI
import SwiftData
import ContratoViagemFinancas

/// Lê o arquivo e mostra a revisão, ou o erro.
struct ImportarViagemView: View {
    let url: URL
    /// `true` quando o arquivo é a cópia entregue pelo iOS (abrir com…).
    var apagarArquivo = false
    
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var previa: PreviaImportacaoViagem?
    @State private var erro: String?
    
    var body: some View {
        NavigationStack {
            Group {
                if let previa {
                    RevisaoImportacaoViagemView(previa: previa)
                } else if let erro {
                    ContentUnavailableView {
                        Label("Não foi possível abrir",
                              systemImage: "exclamationmark.triangle")
                    } description: {
                        Text(erro)
                    } actions: {
                        Button("Tentar de novo") {
                            self.erro = nil
                            Task { await carregar() }
                        }
                    }
                } else {
                    ProgressView("Lendo o arquivo…")
                }
            }
            .navigationTitle("Despesas de viagem")
            .impedeSincronizar()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
        .task {
            await carregar()
        }
        .onDisappear {
            // A cópia que o iOS entregou só sai quando a importação termina ou é cancelada.
            if apagarArquivo {
                try? FileManager.default.removeItem(at: url)
            }
        }
    }
    
    private func carregar() async {
        guard previa == nil, erro == nil else { return }
        
        do {
            let pacote = try await LeituraPacoteViagem.ler(url)
            previa = try PreviaImportacaoViagem(pacote, em: context)
        } catch {
            erro = error.localizedDescription
        }
    }
}

/// As escolhas da importação e o botão Importar.
struct RevisaoImportacaoViagemView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Categoria.nome) private var categorias: [Categoria]
    @Query(sort: \Conta.nome) private var contas: [Conta]
    
    @State private var rascunho: RascunhoImportacaoViagem
    @State private var importadas: Int?
    @State private var erro: String?
    
    init(previa: PreviaImportacaoViagem) {
        _rascunho = State(initialValue: RascunhoImportacaoViagem(previa: previa))
    }
    
    private var previa: PreviaImportacaoViagem { rascunho.previa }
    private var existentes: [String] { categorias.map(\.nome) }
    private var todasMarcadas: Bool { rascunho.selecionados.count == previa.novas.count }
    
    var body: some View {
        Form {
            secaoViagem
            
            if !previa.novas.isEmpty {
                secaoOpcoes
                secaoCategorias
            }
            
            secaoDespesas
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Importar (\(rascunho.selecionados.count))", action: importar)
                    .disabled(!rascunho.podeImportar)
            }
        }
        .alert("Importação concluída",
               isPresented: Binding(get: { importadas != nil },
                                    set: { if !$0 { importadas = nil } }),
               presenting: importadas) { _ in
            Button("OK") { dismiss() }
        } message: { total in
            Text(total == 1 ? "1 despesa importada." : "\(total) despesas importadas.")
        }
        .alert("Nada foi importado",
               isPresented: Binding(get: { erro != nil },
                                    set: { if !$0 { erro = nil } })) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(erro ?? "")
        }
    }
    
    // MARK: - Seções
    
    private var secaoViagem: some View {
        Section {
            LabeledContent("Viagem", value: previa.pacote.viagem.nome)
            LabeledContent("Rota", value: previa.pacote.viagem.rota)
        } footer: {
            if previa.novas.isEmpty {
                Text("Todas as despesas deste arquivo já foram importadas.")
            } else if previa.quantasJaImportadas > 0 {
                Text("\(previa.quantasJaImportadas) despesa(s) deste arquivo já foram importadas e não entram de novo.")
            }
        }
    }
    
    private var secaoOpcoes: some View {
        Section {
            PickerFormaPagamento(forma: $rascunho.opcoes.forma)
            PickerConta(conta: $rascunho.conta, contas: contas)
            Toggle("Já foram pagas", isOn: $rascunho.opcoes.pagas)
            Toggle("Nome da viagem na descrição", isOn: $rascunho.opcoes.nomeDaViagemNaDescricao)
        } header: {
            Text("Opções")
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                Text(rascunho.opcoes.pagas
                     ? "Ficam pagas na data de cada despesa, sem lembrete."
                     : "Ficam a pagar, com o lembrete padrão.")
                
                if let aviso = rascunho.opcoes.avisoDoCredito {
                    Label(aviso, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.orange)
                }
            }
        }
    }
    
    private var secaoCategorias: some View {
        Section("Categorias") {
            ForEach(previa.codigosDasNovas, id: \.self) { codigo in
                Picker(MapaCategorias.nomeDeOrigem(codigo),
                       selection: Binding(
                        get: { rascunho.categoriaEscolhida(para: codigo, existentes: existentes) },
                        set: { rascunho.definirCategoria($0, para: codigo) })) {
                            ForEach(rascunho.opcoesDeCategoria(para: codigo, existentes: existentes), id: \.self) { nome in
                                Text(rascunho.seraCriada(nome, existentes: existentes) ? "\(nome) (nova)" : nome)
                                    .tag(nome)
                            }
                        }
            }
        }
    }
    
    private var secaoDespesas: some View {
        Section {
            ForEach(previa.linhas) { linha in
                linhaDespesa(linha)
            }
        } header: {
            HStack {
                Text("Despesas")
                Spacer()
                if previa.novas.count > 1 {
                    Button(todasMarcadas ? "Desmarcar todas" : "Marcar todas") {
                        rascunho.marcarTodas(!todasMarcadas)
                    }
                    .font(.footnote)
                    .textCase(nil)
                }
            }
        } footer: {
            if rascunho.podeImportar {
                Text("Total a importar: \(rascunho.totalSelecionado.formatted(.reais))")
            }
        }
    }
    
    private func linhaDespesa(_ linha: PreviaImportacaoViagem.Linha) -> some View {
        let nova = linha.situacao == .nova
        let marcada = rascunho.selecionada(linha.id)
        
        return Button {
            rascunho.alternar(linha.id)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: nova ? (marcada ? "checkmark.circle.fill" : "circle") : "checkmark.circle")
                    .foregroundStyle(nova && marcada ? Color.accentColor : Color.secondary)
                    .font(.title3)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(rascunho.opcoes.descricao(de: linha.item, viagem: previa.pacote.viagem))
                        .lineLimit(1)
                    Text(nova ? linha.item.data.formatted(date: .abbreviated, time: .omitted) : "Já importada")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                Text(linha.valor, format: .reais)
                    .monospacedDigit()
            }
        }
        .foregroundStyle(nova ? Color.primary : Color.secondary)
        .disabled(!nova)
        .accessibilityAddTraits(marcada ? .isSelected : [])
    }
    
    // MARK: - Importar
    
    private func importar() {
        do {
            let total = try rascunho.importar(em: context)
            
            // Os avisos e o widget já são atualizados pelo ContentView a cada
            // gravação (ModelContext.didSave). Aqui, só a permissão de notificação,
            // quando as despesas ficam a pagar.
            if rascunho.vaiAvisar {
                let contexto = context
                Task {
                    await Sincronizador.compartilhado.agendarPedindoPermissao(contexto: contexto)
                }
            }
            
            importadas = total
        } catch {
            erro = error.localizedDescription
        }
    }
}
