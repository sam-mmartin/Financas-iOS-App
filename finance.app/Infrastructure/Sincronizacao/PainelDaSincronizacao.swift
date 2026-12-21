//
//  PainelDaSincronizacao.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import Observation
import SwiftData

/// Quando sincronizar, e o que a tela mostra sobre isso.
@MainActor
@Observable
final class PainelDaSincronizacao {
    nonisolated struct Recebimento: Equatable, Sendable {
        let texto: String
        let data: Date
    }
    
    static let doApp = PainelDaSincronizacao(nuvem: .doApp, conta: .doApp)
    
    private static let chaveUltima = "sincronizacao.ultima"
    private static let chaveAvisos = "sincronizacao.avisos"
    private static let maximoDeAvisos = 30
    
    /// `nil` enquanto o Chaveiro não respondeu.
    private(set) var conectada: Bool?
    private(set) var codigo: String?
    private(set) var ocupada = false
    private(set) var ultima: Date?
    private(set) var recebimento: Recebimento?
    /// Os conflitos ficam até a pessoa limpar: numa sincronização automática, ninguém
    /// estava olhando.
    private(set) var avisos: [String]
    /// Um problema que pede uma ação. Falta de internet não entra aqui.
    private(set) var erro: String?
    
    @ObservationIgnored private let nuvem: SincronizacaoDaNuvem
    @ObservationIgnored private let conta: ContaDropbox
    @ObservationIgnored private let preferencias: UserDefaults
    @ObservationIgnored private var espera: Task<Void, Never>?
    
    init(nuvem: SincronizacaoDaNuvem, conta: ContaDropbox, preferencias: UserDefaults = .standard) {
        self.nuvem = nuvem
        self.conta = conta
        self.preferencias = preferencias
        ultima = preferencias.object(forKey: Self.chaveUltima) as? Date
        avisos = preferencias.stringArray(forKey: Self.chaveAvisos) ?? []
    }
    
    // MARK: - Automática
    
    /// Sincroniza daqui a pouco. Várias gravações seguidas viram uma sincronização só.
    func agendar(_ contexto: ModelContext, espera tempo: Duration = .seconds(5)) {
        espera?.cancel()
        
        espera = Task {
            try? await Task.sleep(for: tempo)
            
            guard !Task.isCancelled else {
                return
            }
            
            espera = nil                    // daqui em diante, uma gravação nova agenda outra
            await automatica(contexto)
        }
    }
    
    /// Ao sair do app: envia já o que estava esperando, porque o iOS suspende o app em
    /// poucos segundos.
    func antecipar(_ contexto: ModelContext) {
        guard espera != nil || ocupada else {
            return
        }
        
        espera?.cancel()
        espera = nil
        
        let tempo = TempoExtra()
        
        Task {
            await automatica(contexto)
            tempo.terminar()
        }
    }
    
    /// Se há algo esperando para ir, ou indo agora.
    var temPendencia: Bool {
        espera != nil || ocupada
    }
    
    /// Como `antecipar`, mas espera terminar. O Mac usa ao encerrar o app.
    func concluir(_ contexto: ModelContext) async {
        espera?.cancel()
        espera = nil
        await automatica(contexto)
    }
    
    func automatica(_ contexto: ModelContext) async {
        guard (try? await conta.conectada()) == true, (try? nuvem.codigo()) != nil else {
            return
        }
        
        await nuvem.aguardar()
        
        do {
            try await sincronizar(contexto)
        } catch SincronizacaoDaNuvem.Erro.formularioAberto {
            if espera == nil {
                agendar(contexto, espera: .seconds(20))
            }
        } catch {
            // `sincronizar` já guardou o que precisa ser mostrado.
        }
    }
    
    // MARK: - Pela tela
    
    func sincronizar(_ contexto: ModelContext) async throws {
        ocupada = true
        defer { ocupada = false }
        
        do {
            registrar(try await nuvem.sincronizar(contexto))
        } catch {
            if !Self.passageiro(error) {
                erro = error.localizedDescription
            }
            
            await conferir()                // o acesso pode ter sido revogado
            throw error
        }
    }
    
    func conferir() async {
        conectada = (try? await conta.conectada()) ?? false
        codigo = try? nuvem.codigo()
    }
    
    func conectar(codigo: String, login: LoginDropbox) async throws {
        try await conta.entrar(codigo: codigo, login: login)
        erro = nil
        await conferir()
    }
    
    func desconectar() async throws {
        espera?.cancel()
        espera = nil
        await nuvem.aguardar()
        
        // A próxima conta pode ser outra, com outro arquivo.
        try nuvem.esquecerBase()
        try await conta.sair()
        erro = nil
        await conferir()
    }
    
    func criarCodigo() async throws {
        try await nuvem.criarCodigo()
        await conferir()
    }
    
    func usar(codigo: String) async throws {
        try await nuvem.usar(codigo: codigo)
        erro = nil
        await conferir()
    }
    
    func substituirNuvem(com contexto: ModelContext) async throws {
        try await nuvem.substituirNuvem(com: contexto)
        erro = nil
        await conferir()
    }
    
    func copias() -> [CopiasDeSeguranca.Copia] {
        nuvem.copiasGuardadas()
    }
    
    /// A gravação avisa o app, que sincroniza em seguida como depois de qualquer mudança.
    func restaurar(_ copia: CopiasDeSeguranca.Copia, em contexto: ModelContext) async throws -> String? {
        try await nuvem.restaurar(copia, em: contexto)
    }
    
    func limparAvisos() {
        avisos = []
        preferencias.removeObject(forKey: Self.chaveAvisos)
    }
    
    // MARK: - Resultado
    
    private func registrar(_ resultado: SincronizacaoDaNuvem.Resultado) {
        let agora = Date.now
        ultima = agora
        erro = nil
        preferencias.set(agora, forKey: Self.chaveUltima)
        
        if let recebido = resultado.recebido {
            recebimento = Recebimento(texto: recebido, data: agora)
        }
        
        if !resultado.conflitos.isEmpty {
            avisos = Array((avisos + resultado.conflitos.map(\.texto)).suffix(Self.maximoDeAvisos))
            preferencias.set(avisos, forKey: Self.chaveAvisos)
        }
    }
    
    /// Falhas que se resolvem sozinhas na próxima tentativa.
    private static func passageiro(_ erro: any Error) -> Bool {
        switch erro {
        case is URLError, is CancellationError:
            true
        case ErroDropbox.foraDoAr, ErroDropbox.mudouNaNuvem, ErroDropbox.respostaInvalida:
            true
        case SincronizacaoDaNuvem.Erro.nuvemOcupada, SincronizacaoDaNuvem.Erro.formularioAberto:
            true
        default:
            false
        }
    }
}
