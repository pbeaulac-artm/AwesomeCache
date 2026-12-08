//
//  SceneDelegate.swift
//  Example
//
//  Created by Alexander Schuch on 12/07/14.
//  Copyright (c) 2014 Alexander Schuch. All rights reserved.
//

import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

	var window: UIWindow?

	func sceneWillResignActive(_ scene: UIScene) {
		// Sent when the scene is about to move from active to inactive state. This can occur for certain types of temporary interruptions (such as an incoming phone call or SMS message) or when the user quits the application and it begins the transition to the background state.
		// Use this method to pause ongoing tasks, disable timers, and throttle down OpenGL ES frame rates. Games should use this method to pause the game.
	}

	func sceneDidEnterBackground(_ scene: UIScene) {
		// Use this method to release shared resources, save user data, invalidate timers, and store enough scene state information to restore your scene to its current state in case it is destroyed later.
	}

	func sceneWillEnterForeground(_ scene: UIScene) {
		// Called as part of the transition from the background to the inactive state; here you can undo many of the changes made on entering the background.
	}

	func sceneDidBecomeActive(_ scene: UIScene) {
		// Restart any tasks that were paused (or not yet started) while the scene was inactive. If the scene was previously in the background, optionally refresh the user interface.
	}

}
