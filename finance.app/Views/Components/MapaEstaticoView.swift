//
//  MapaEstaticoView.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import SwiftUI
import MapKit

#if os(iOS)
import UIKit
private typealias ImagemDoSistema = UIImage
#else
import AppKit
private typealias ImagemDoSistema = NSImage
#endif

struct MapaEstaticoView: View {
    let latitude: Double
    let longitude: Double
    var altura: CGFloat = 160
    var metros: CLLocationDistance = 400
    
    @Environment(\.colorScheme) private var esquema
    @Environment(\.displayScale) private var escala
    @State private var imagem: ImagemDoSistema?
    
    private struct Chave: Hashable {
        let latitude: Double
        let longitude: Double
        let largura: Int
        let escuro: Bool
    }
    
    var body: some View {
        GeometryReader { geometria in
            ZStack {
                if let imagem {
                    Self.desenhar(imagem)
                        .resizable()
                        .scaledToFit()
                } else {
                    Rectangle()
                        .fill(.quaternary)
                }
                
                Image(systemName: "mappin.circle.fill")
                    .font(.title)
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .red)
                    .shadow(radius: 2)
            }
            .frame(width: geometria.size.width, height: altura)
            .clipped()
            .task(id: Chave(latitude: latitude,
                            longitude: longitude,
                            largura: Int(geometria.size.width),
                            escuro: esquema == .dark)) {
                await gerar(largura: geometria.size.width)
            }
        }
        .frame(height: altura)
        .accessibilityHidden(true)
    }
    
    private static func desenhar(_ imagem: ImagemDoSistema) -> Image {
        #if os(iOS)
        return Image(uiImage: imagem)
        #else
        return Image(nsImage: imagem)
        #endif
    }
    
    private func gerar(largura: CGFloat) async {
        guard largura > 0 else {
            return
        }
        
        let opcoes = MKMapSnapshotter.Options()
        opcoes.region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
            latitudinalMeters: metros,
            longitudinalMeters: metros)
        opcoes.size = CGSize(width: largura, height: altura)
        
        let escuro = esquema == .dark
        
        #if os(iOS)
        let escala = escala
        
        opcoes.traitCollection = UITraitCollection { tracos in
            tracos.userInterfaceStyle = escuro ? .dark : .light
            tracos.displayScale = escala
        }
        #else
        opcoes.appearance = NSAppearance(named: escuro ? .darkAqua : .aqua)
        #endif
        
        let foto = try? await MKMapSnapshotter(options: opcoes).start()
        
        guard !Task.isCancelled else {
            return
        }
        
        imagem = foto?.image
    }
}

#Preview {
    Form {
        MapaEstaticoView(latitude: -23.5505, longitude: -46.6333)
    }
}
