//
//  LPAppearance.swift
//  LifePocket
//

import UIKit

enum LPAppearance {
    static func configure() {
        let background = UIColor(named: "LPBackground")
        let card = UIColor(named: "LPCard")

        if let background {
            UITableView.appearance().backgroundColor = background
            UICollectionView.appearance().backgroundColor = background
        }
        if let card {
            UITableViewCell.appearance().backgroundColor = card
        }
    }
}