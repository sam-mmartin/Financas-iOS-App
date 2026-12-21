//
//  DespesaFormView.swift
//  finance.app
//
//  Created by Samuel on 30/10/26.
//
import SwiftUI
import SwiftData

struct DespesaFormView: View {
    private let despesa: Despesa?
    /// Quem abriu o formulário pode cuidar da exclusão (a lista mostra o "Desfazer").
    private let aoExcluir: ((Despesa) -> Void)?
    
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var fase
    @Query(sort: \Conta.nome) private var contas: [Conta]
    
    @State private var rascunho: RascunhoDespesa
    
    @State private var notificacoesNegadas = false
    @State private var erroLocal: String?
    @State private var buscandoLocal = false
    @State private var tarefaLocal: Task<Void, Never>?
    @State private var escolhendoNoMapa = false
    
    init(despesa: Despesa? = nil, dataInicial: Date = .now, aoExcluir: ((Despesa) -> Void)? = nil) {
        self.despesa = despesa
        self.aoExcluir = aoExcluir
        _rascunho = State(initialValue: RascunhoDespesa(despesa: despesa,
                                                        dataInicial: dataInicial))
    }
    
    private var lembrete: Date? {
        rascunho.lembrete()
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Descrição", text: $rascunho.descricao)
                    TextField("Valor", value: $rascunho.valor, format: .reais)
                        .keyboardType(.decimalPad)
                    DatePicker("Data", selection: $rascunho.data, displayedComponents: .date)
                        .onChange(of: rascunho.data) {
                            rascunho.acompanharData()
                        }
                    
                    PickerCategoria(categoria: $rascunho.categoria)
                } footer: {
                    if rascunho.valorComCasasDemais {
                        AvisoCasasDecimais()
                    }
                    
                    if let origem = despesa?.recorrencia?.descricao {
                        Text("Lançamento da recorrência \(origem). Mudanças aqui valem só para este mês.")
                    }
                }
                
                Section("Pagamento") {
                    PickerFormaPagamento(forma: $rascunho.forma)
                    PickerConta(conta: $rascunho.conta, contas: contas)
                    Toggle("Já foi paga", isOn: $rascunho.paga)
                        .onChange(of: rascunho.paga) { _, paga in
                            if paga && despesa == nil {
                                rascunho.sugerirDataPagamento()
                            }
                        }
                    
                    if rascunho.paga {
                        DatePicker("Pago em", selection: $rascunho.dataPagamento, displayedComponents: .date)
                    }
                }
                
                secaoLembrete
                
                secaoLocal
                
                if despesa != nil {
                    Section {
                        BotaoConfirmado("Excluir despesa",
                                        pergunta: "Excluir esta despesa?",
                                        acao: excluir)
                    }
                }
            }
            .formularioEdicao(despesa == nil ? "Nova despesa" : "Editar despesa",
                              podeSalvar: rascunho.podeSalvar,
                              salvar: salvar,
                              altura: 560)
            .sheet(isPresented: $escolhendoNoMapa) {
                SeletorLocalView(inicial: rascunho.local) { escolhido in
                    rascunho.local = escolhido
                    erroLocal = nil
                }
            }
            .task(id: fase) {
                guard fase == .active else {
                    return
                }
                
                notificacoesNegadas = await Notificador.permissaoNegada()
            }
        }
        .onDisappear {
            tarefaLocal?.cancel()
        }
    }
    
    // MARK: - Lembrete
    
    @ViewBuilder
    private var secaoLembrete: some View {
        if !rascunho.paga {
            Section {
                Picker("Lembrete", selection: $rascunho.opcaoLembrete) {
                    ForEach(Lembretes.Opcao.allCases) { opcao in
                        Text(opcao.nome).tag(opcao)
                    }
                }
                
                if rascunho.opcaoLembrete == .personalizado {
                    DatePicker("Avisar em",
                               selection: $rascunho.lembretePersonalizado,
                               displayedComponents: [.date, .hourAndMinute])
                } else if let lembrete {
                    LabeledContent("Aviso", value: lembrete.formatted(
                        date: .abbreviated,
                        time: .shortened
                    ))
                }
                
                if notificacoesNegadas && lembrete != nil {
                    BotaoAbrirAjustes("Ligar notificações nos Ajustes")
                }
            } header: {
                Text("Lembrete")
            } footer: {
                if notificacoesNegadas && lembrete != nil {
                    Text("As notificações do app estão desligadas: o lembrete fica salvo, mas não avisa.")
                } else if let lembrete, lembrete <= .now {
                    Text("Esse horário já passou: não haverá aviso.")
                }
            }
        }
    }
    
    // MARK: Local
    
    @ViewBuilder
    private var secaoLocal: some View {
        Section("Local") {
            if let atual = rascunho.local {
                Button {
                    escolhendoNoMapa = true
                } label: {
                    MapaEstaticoView(latitude: atual.latitude,
                                     longitude: atual.longitude)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Mapa do local. Toque para ajustar.")
                
                
                TextField("Nome do local",
                          text: Binding(
                            get: { rascunho.local?.nome ?? "" },
                            set: { rascunho.local?.nome = Busca.termo($0) == nil ? nil : $0 }
                          ))
                
                Button("Alterar no mapa", systemImage: "map") {
                    escolhendoNoMapa = true
                }
                
                Button("Remover local", role: .destructive) {
                    rascunho.local = nil
                }
            } else if buscandoLocal {
                HStack {
                    ProgressView()
                    Text("Obtendo localização...")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Cancelar", action: cancelarBusca)
                        .buttonStyle(.borderless)
                }
            } else {
#if os(iOS)
                Button("Usar local atual", systemImage: "location", action: buscarLocal)
#endif
                Button("Escolher no mapa",
                       systemImage: "map") {
                    escolhendoNoMapa = true
                }
                
                if let erroLocal {
                    Text(erroLocal)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    BotaoAbrirAjustes()
                }
            }
        }
    }
    
    // MARK: - Ações
    
    private func salvar() {
        guard rascunho.salvar(editando: despesa, em: context) != nil else {
            return
        }
        
        context.salvarAgora()
        
        if rascunho.vaiAvisar() {
            let contexto = context
            Task {
                await Sincronizador.compartilhado.agendarPedindoPermissao(contexto: contexto)
            }
        }
        
        dismiss()
    }
    
    private func excluir() {
        if let despesa {
            if let aoExcluir {
                aoExcluir(despesa)
            } else {
                context.delete(despesa)
                context.salvarAgora()
            }
        }
        
        dismiss()
    }
    
    private func buscarLocal() {
        tarefaLocal?.cancel()
        buscandoLocal = true
        erroLocal = nil
        
        tarefaLocal = Task {
            defer {
                if !Task.isCancelled {
                    buscandoLocal = false
                }
            }
            
            do {
                rascunho.local = try await Localizador.localAtual()
            } catch where Task.isCancelled {
                
            } catch ErroLocalizacao.negada {
                erroLocal = "Sem permissão de localização. Você pode liberar nos Ajustes do iOS."
            } catch {
                erroLocal = "Não foi possível obter uma localização precisa agora. Tente de novo ou escolha no mapa."
            }
        }
    }
    
    private func cancelarBusca() {
        tarefaLocal?.cancel()
        tarefaLocal = nil
        buscandoLocal = false
    }
}
