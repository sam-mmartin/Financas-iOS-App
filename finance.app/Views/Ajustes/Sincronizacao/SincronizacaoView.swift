//
//  SincronizacaoView.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import AuthenticationServices
import SwiftData
import SwiftUI

struct SincronizacaoView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.webAuthenticationSession) private var paginaDeLogin
    
    @State private var executando = false
    @State private var digitandoCodigo = false
    @State private var codigoDigitado = ""
    @State private var confirmandoSaida = false
    @State private var confirmandoSubstituicao = false
    @State private var erro: String?
    
    private let painel = PainelDaSincronizacao.doApp
    
    private var ocupada: Bool {
        executando || painel.ocupada
    }
    
    var body: some View {
        ListaAgrupada {
            if painel.conectada == true {
                if painel.codigo != nil {
                    secaoSincronizar
                    secaoAvisos
                }
                
                secaoCodigo
            }
            
            secaoDropbox
        }
        .navigationTitle("Sincronização")
        .task {
            await painel.conferir()
        }
        .confirmationDialog("Substituir o arquivo do Dropbox?",
                            isPresented: $confirmandoSubstituicao,
                            titleVisibility: .visible) {
            Button("Substituir pelos dados deste aparelho", role: .destructive) {
                substituir()
            }
        } message: {
            Text("Já existe um arquivo de sincronização. Se o outro aparelho tem o código, cancele e use “Já tenho um código”. Substitua só se o código se perdeu.")
        }
        .alert("Não foi possível concluir",
               isPresented: Binding(get: { erro != nil },
                                    set: { if !$0 { erro = nil } }),
               presenting: erro) { _ in
            Button("OK") {}
        } message: { erro in
            Text(erro)
        }
    }
    
    // MARK: - Seções
    
    private var secaoSincronizar: some View {
        Section {
            Button {
                executar {
                    try await painel.sincronizar(context)
                }
            } label: {
                HStack {
                    Label("Sincronizar agora", systemImage: "arrow.triangle.2.circlepath")
                    Spacer()
                    
                    if ocupada {
                        ProgressView()
                    }
                }
            }
            .disabled(ocupada)
            .linhaClicavel()
            
            LabeledContent("Última sincronização") {
                if let ultima = painel.ultima {
                    Text(ultima, format: .dateTime.day().month().hour().minute())
                } else {
                    Text("Nunca")
                }
            }
            
            if let recebimento = painel.recebimento {
                LabeledContent("Último recebimento", value: recebimento.texto)
            }
            
            if let problema = painel.erro {
                Label(problema, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
            }
            
            
            NavigationLink {
                CopiasView()
            } label: {
                Label("Cópias de segurança", systemImage: "clock.arrow.circlepath")
            }
        } footer: {
            Text("O app também sincroniza sozinho ao abrir e depois de cada mudança.")
        }
    }
    
    @ViewBuilder
    private var secaoAvisos: some View {
        if !painel.avisos.isEmpty {
            Section {
                ForEach(Array(painel.avisos.enumerated()), id: \.offset) { _, aviso in
                    Text(aviso)
                }
                
                Button("Limpar avisos") {
                    painel.limparAvisos()
                }
            } header: {
                Text("Para conferir")
            }
        }
    }
    
    private var secaoCodigo: some View {
        Section {
            if let codigo = painel.codigo {
                DisclosureGroup("Mostrar o código") {
                    Text(codigo)
                        .font(.body.monospaced())
                        .textSelection(.enabled)
                    
                    Button("Copiar", systemImage: "doc.on.doc") {
                        AreaDeTransferencia.copiar(codigo)
                    }
                }
            } else {
                Button("Criar um código", systemImage: "key") {
                    criarCodigo()
                }
                .disabled(ocupada)
            }
            
            if digitandoCodigo {
                TextField("Código do outro aparelho", text: $codigoDigitado)
                    .font(.body.monospaced())
                    .autocorrectionDisabled()
                
                Button("Usar este código") {
                    usarCodigo()
                }
                .disabled(ocupada || ChaveDeSincronizacao(codigo: codigoDigitado) == nil)
            } else {
                Button(painel.codigo == nil ? "Já tenho um código" : "Usar outro código") {
                    digitandoCodigo = true
                }
                .disabled(ocupada)
            }
        } header: {
            Text("Código de sincronização")
        } footer: {
            Text("O código protege o arquivo no Dropbox. Crie no primeiro aparelho e use o mesmo no outro. Guarde uma cópia: sem ele, ninguém abre o arquivo, nem você.")
        }
    }
    
    private var secaoDropbox: some View {
        Section {
            switch painel.conectada {
            case true?:
                Label("Conectado", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                
                Button("Desconectar", role: .destructive) {
                    confirmandoSaida = true
                }
                .disabled(ocupada)
                .confirmationDialog("Desconectar o Dropbox?",
                                    isPresented: $confirmandoSaida,
                                    titleVisibility: .visible) {
                    Button("Desconectar", role: .destructive) {
                        executar {
                            try await painel.desconectar()
                        }
                    }
                } message: {
                    Text("Os dados deste aparelho e o arquivo no Dropbox continuam onde estão.")
                }
                
            case false?:
                if let problema = painel.erro {
                    Label(problema, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.orange)
                }
                
                Button("Conectar ao Dropbox...", systemImage: "link") {
                    conectar()
                }
                .disabled(ocupada)
                
            case nil:
                ProgressView()
            }
        } header: {
            Text("Dropbox")
        } footer: {
            Text("O app só enxerga a própria pasta no seu Dropbox, e nenhum outro arquivo. Conecte a mesma conta nos dois aparelhos.")
        }
    }
    
    // MARK: - Ações
    
    private func conectar() {
        executar {
            let login = LoginDropbox()
            let volta = try await paginaDeLogin.authenticate(using: login.endereco,
                                                             callbackURLScheme: LoginDropbox.esquema)
            
            try await painel.conectar(codigo: login.codigo(em: volta), login: login)
            
            if painel.codigo != nil {
                try await painel.sincronizar(context)
            }
        }
    }
    
    private func criarCodigo() {
        executar {
            try await painel.criarCodigo()
            try await painel.sincronizar(context)
        }
    }
    
    private func usarCodigo() {
        executar {
            try await painel.usar(codigo: codigoDigitado)
            codigoDigitado = ""
            digitandoCodigo = false
            try await painel.sincronizar(context)
        }
    }
    
    private func substituir() {
        executar {
            try await painel.substituirNuvem(com: context)
            try await painel.sincronizar(context)
        }
    }
    
    private func executar(_ acao: @escaping () async throws -> Void) {
        executando = true
        
        Task {
            defer { executando = false }
            
            do {
                try await acao()
            } catch let falha as ASWebAuthenticationSessionError where falha.code == .canceledLogin {
                // Fechar a página de login não é um erro.
            } catch SincronizacaoDaNuvem.Erro.nuvemJaTemDados {
                confirmandoSubstituicao = true
            } catch {
                erro = error.localizedDescription
            }
        }
    }
}

#Preview(traits: .dadosExemplo) {
    NavigationStack {
        SincronizacaoView()
    }
}
