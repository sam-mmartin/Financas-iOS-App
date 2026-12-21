//
//  Localizador.swift
//  finance.app
//
//  Created by Samuel on 04/11/26.
//
import CoreLocation
import MapKit

enum ErroLocalizacao: Error {
    case negada
    case indisponivel
}

@MainActor
enum Localizador {
    #if os(iOS)
    static func localAtual(limite: Duration = .seconds(15)) async throws -> Local {
        let (decisao, avisarDecisao) = AsyncStream.makeStream(of: Void.self)
        
        var local = try await withThrowingTaskGroup(of: Local.self) { grupo in
            grupo.addTask {
                try await primeiraPosicao() {
                    avisarDecisao.yield()
                    avisarDecisao.finish()
                }
            }
            
            grupo.addTask {
                for await _ in decisao { break }
                try await Task.sleep(for: limite)
                throw ErroLocalizacao.indisponivel
            }
            
            let local = try await grupo.next()!
            grupo.cancelAll()
            
            return local
        }
        
        local.nome = await nome(latitude: local.latitude,
                                longitude: local.longitude)
        
        try Task.checkCancellation()
        
        return local
    }
    #else
    /// O Mac não tem a sessão de localização usada aqui, e quase nunca é nele que a
    /// despesa acontece: lá, o local é escolhido no mapa.
    static func localAtual() async throws -> Local {
        throw ErroLocalizacao.indisponivel
    }
    #endif
    
    static func nome(latitude: Double, longitude: Double, limite: Duration = .seconds(3)) async -> String? {
        let posicao = CLLocation(latitude: latitude,
                                 longitude: longitude)
        guard let pedido = MKReverseGeocodingRequest(location: posicao) else {
            return nil
        }
        
        let prazo = Task {
            try? await Task.sleep(for: limite)
            
            if !Task.isCancelled {
                pedido.cancel()
            }
        }
        
        defer {
            prazo.cancel()
        }
        
        guard let itens = try? await pedido.mapItems,
              let item = itens.first else {
            return nil
        }
        
        return item.name ?? item.address?.shortAddress
    }
    
    #if os(iOS)
    private static func primeiraPosicao(aoDecidirPermissao: @escaping @Sendable () -> Void) async throws -> Local {
        let sessao = CLServiceSession(authorization: .whenInUse)
        
        defer {
            sessao.invalidate()
        }
        
        for try await atualizacao in CLLocationUpdate.liveUpdates() {
            if !atualizacao.authorizationRequestInProgress {
                aoDecidirPermissao()
            }
            
            if atualizacao.authorizationDenied || atualizacao.authorizationDeniedGlobally ||
                atualizacao.authorizationRestricted {
                throw ErroLocalizacao.negada
            }
            
            if let posicao = atualizacao.location,
               Local.precisaoSuficiente(posicao.horizontalAccuracy) {
                return Local(latitude: posicao.coordinate.latitude,
                             longitude: posicao.coordinate.longitude,
                             nome: nil)
            }
        }
        
        throw ErroLocalizacao.indisponivel
    }
    #endif
}
