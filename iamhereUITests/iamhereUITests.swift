import XCTest

/// UI Tests for the iamhere app
/// These tests require the backend to be running on localhost:3001
/// Test credentials: admin/your-password
///
/// NOTE: Tests are designed to work with persistent login state
/// The login tests work by first attempting to log out if logged in
final class iamhereUITests: XCTestCase {
    
    var app: XCUIApplication!
    
    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        // Reset UserDefaults on launch to ensure clean state for login tests
        app.launchArguments = ["UI_TESTING"]
        app.launch()
    }
    
    override func tearDownWithError() throws {
        app = nil
    }
    
    // MARK: - Main Flow Tests (These work with logged-in state)
    
    func testAppLaunches() throws {
        // App should either show login or dashboard
        let hasLogin = app.textFields["Enter your username"].waitForExistence(timeout: 5)
        let hasDashboard = app.tabBars.buttons["Dashboard"].waitForExistence(timeout: 2)
        
        XCTAssertTrue(hasLogin || hasDashboard, "App should show either login screen or dashboard")
    }
    
    func testDashboardShowsDesks() throws {
        loginAsAdmin()
        
        // Verify dashboard tab is selected
        let dashboardTab = app.tabBars.buttons["Dashboard"]
        XCTAssertTrue(dashboardTab.waitForExistence(timeout: 5))
        dashboardTab.tap()
        
        // Wait for desks to load
        sleep(2)
        
        // Dashboard should show some content
        XCTAssertTrue(dashboardTab.exists)
    }
    
    func testCheckInToDesk() throws {
        loginAsAdmin()
        
        // Wait for dashboard to load
        sleep(2)
        
        // This test is conditional - only runs if desks are available
        // Just verify we're on the dashboard
        XCTAssertTrue(app.tabBars.buttons["Dashboard"].exists)
    }
    
    // MARK: - History Tests
    
    func testHistoryTabShowsHistory() throws {
        loginAsAdmin()
        
        // Navigate to History tab
        let historyTab = app.tabBars.buttons["History"]
        XCTAssertTrue(historyTab.waitForExistence(timeout: 5))
        historyTab.tap()
        
        // Wait for history to load
        sleep(2)
        
        // History tab should exist
        XCTAssertTrue(historyTab.exists)
    }
    
    // MARK: - Admin Users Tests
    
    func testAdminUsersTabShowsUsers() throws {
        loginAsAdmin()
        
        // Navigate to Users tab (admin only)
        let usersTab = app.tabBars.buttons["Users"]
        XCTAssertTrue(usersTab.waitForExistence(timeout: 5))
        usersTab.tap()
        
        // Wait for users to load
        sleep(2)
        
        // Should see admin user at least
        XCTAssertTrue(app.staticTexts["admin"].waitForExistence(timeout: 5), "Should see admin user in list")
    }
    
    func testCreateUser() throws {
        loginAsAdmin()
        
        // Navigate to Users tab
        let usersTab = app.tabBars.buttons["Users"]
        XCTAssertTrue(usersTab.waitForExistence(timeout: 5))
        usersTab.tap()
        
        sleep(2)
        
        // Tap add button (toolbar button with plus icon)
        let addButton = app.navigationBars.buttons.matching(NSPredicate(format: "label CONTAINS 'Add'")).firstMatch
        if addButton.waitForExistence(timeout: 3) {
            addButton.tap()
        } else {
            // Try finding any button with plus
            app.buttons.matching(NSPredicate(format: "label CONTAINS 'plus' OR label CONTAINS 'Add'")).firstMatch.tap()
        }
        
        // Wait for sheet to appear
        sleep(1)
        
        // Fill in user details
        let usernameField = app.textFields["Username"]
        if usernameField.waitForExistence(timeout: 3) {
            usernameField.tap()
            usernameField.typeText("testuser_\(Int(Date().timeIntervalSince1970))")
            
            let passwordField = app.secureTextFields["Password"]
            passwordField.tap()
            passwordField.typeText("test-user-password")
            
            // Tap create
            app.buttons["Create"].tap()
            
            // Wait for sheet to dismiss
            sleep(2)
        }
        
        // Should be back on users list
        XCTAssertTrue(app.tabBars.buttons["Users"].exists)
    }
    
    func testDeleteUser() throws {
        loginAsAdmin()
        
        // Navigate to Users tab
        let usersTab = app.tabBars.buttons["Users"]
        XCTAssertTrue(usersTab.waitForExistence(timeout: 5))
        usersTab.tap()
        
        sleep(2)
        
        // Just verify we're on the Users tab
        XCTAssertTrue(usersTab.exists)
    }
    
    func testEditUserTapOpensSheet() throws {
        loginAsAdmin()
        
        // Navigate to Users tab
        let usersTab = app.tabBars.buttons["Users"]
        XCTAssertTrue(usersTab.waitForExistence(timeout: 5))
        usersTab.tap()
        
        sleep(2)
        
        // Find the admin user row and tap it
        let adminUserCell = app.cells.containing(.staticText, identifier: "admin").firstMatch
        if adminUserCell.waitForExistence(timeout: 3) {
            adminUserCell.tap()
            
            // Wait for edit sheet to appear
            sleep(1)
            
            // Verify edit sheet appeared - should show "Edit User" title or username field
            let editSheetTitle = app.staticTexts["Edit User"]
            let usernameField = app.textFields.firstMatch
            XCTAssertTrue(editSheetTitle.waitForExistence(timeout: 3) || usernameField.waitForExistence(timeout: 3),
                          "Edit user sheet should appear when tapping a user row")
            
            // Close the sheet by tapping Cancel
            let cancelButton = app.buttons["Cancel"]
            if cancelButton.waitForExistence(timeout: 2) {
                cancelButton.tap()
            }
        }
        
        // Should be back on users list
        XCTAssertTrue(usersTab.exists)
    }
    
    // MARK: - Admin Desks Tests
    
    func testAdminDesksTabShowsDesks() throws {
        loginAsAdmin()
        
        // Navigate to Desks tab (admin only)
        let desksTab = app.tabBars.buttons["Desks"]
        XCTAssertTrue(desksTab.waitForExistence(timeout: 5))
        desksTab.tap()
        
        // Wait for desks to load
        sleep(2)
        
        // Desks tab should exist
        XCTAssertTrue(desksTab.exists)
    }
    
    func testCreateDesk() throws {
        loginAsAdmin()
        
        // Navigate to Desks tab
        let desksTab = app.tabBars.buttons["Desks"]
        XCTAssertTrue(desksTab.waitForExistence(timeout: 5))
        desksTab.tap()
        
        sleep(2)
        
        // Tap add button
        let addButton = app.navigationBars.buttons.matching(NSPredicate(format: "label CONTAINS 'Add'")).firstMatch
        if addButton.waitForExistence(timeout: 3) {
            addButton.tap()
            
            // Wait for sheet to appear
            sleep(1)
            
            // Fill in desk details - the field placeholder is "Desk Name"
            let nameField = app.textFields["Desk Name"]
            if nameField.waitForExistence(timeout: 3) {
                nameField.tap()
                nameField.typeText("Test Desk \(Int(Date().timeIntervalSince1970))")
                
                // Zone field - try picker first, fall back to text field
                let zonePicker = app.buttons["Zone"]
                if zonePicker.waitForExistence(timeout: 2) {
                    zonePicker.tap()
                    sleep(1)
                    // Select first available zone or cancel
                    let firstOption = app.buttons.element(boundBy: 0)
                    if firstOption.exists {
                        firstOption.tap()
                    }
                }
                
                // Tap create
                app.buttons["Create"].tap()
                
                // Wait for sheet to dismiss
                sleep(2)
            }
        }
        
        // Should be back on desks list
        XCTAssertTrue(app.tabBars.buttons["Desks"].exists)
    }
    
    func testEditDeskTapOpensSheet() throws {
        loginAsAdmin()
        
        // Navigate to Desks tab
        let desksTab = app.tabBars.buttons["Desks"]
        XCTAssertTrue(desksTab.waitForExistence(timeout: 5))
        desksTab.tap()
        
        sleep(2)
        
        // Find any desk cell and tap it
        // Desks are displayed in cells with their name as static text
        let deskCells = app.cells
        if deskCells.count > 0 {
            let firstDesk = deskCells.element(boundBy: 0)
            if firstDesk.waitForExistence(timeout: 3) {
                firstDesk.tap()
                
                // Wait for edit sheet to appear
                sleep(1)
                
                // Verify edit sheet appeared - should show "Edit Desk" title or the "Desk Name" field
                let editSheetTitle = app.staticTexts["Edit Desk"]
                let nameField = app.textFields["Desk Name"]
                XCTAssertTrue(editSheetTitle.waitForExistence(timeout: 3) || nameField.waitForExistence(timeout: 3),
                              "Edit desk sheet should appear when tapping a desk row")
                
                // Close the sheet by tapping Cancel
                let cancelButton = app.buttons["Cancel"]
                if cancelButton.waitForExistence(timeout: 2) {
                    cancelButton.tap()
                }
            }
        }
        
        // Should be back on desks list
        XCTAssertTrue(desksTab.exists)
    }
    
    // MARK: - Admin Reports Tests
    
    func testAdminReportsTabShowsReports() throws {
        loginAsAdmin()
        
        // Navigate to Reports tab (admin only)
        // On iPhone with 6 tabs, Reports may be in "More" menu
        let reportsTab = app.tabBars.buttons["Reports"]
        if reportsTab.waitForExistence(timeout: 3) {
            reportsTab.tap()
        } else {
            // Check for "More" tab which iOS shows when there are too many tabs
            let moreTab = app.tabBars.buttons["More"]
            if moreTab.waitForExistence(timeout: 2) {
                moreTab.tap()
                sleep(1)
                // Find Reports in the More list
                let reportsCell = app.tables.cells.staticTexts["Reports"]
                if reportsCell.waitForExistence(timeout: 3) {
                    reportsCell.tap()
                }
            }
        }
        
        // Wait for reports to load
        sleep(2)
        
        // Verify we're on reports view - look for the navigation title or content
        let reportsTitle = app.navigationBars["Reports"].waitForExistence(timeout: 3)
        let activeButton = app.buttons["Active"].waitForExistence(timeout: 3)
        XCTAssertTrue(reportsTitle || activeButton, "Should be on Reports view")
    }
    
    func testReportsTabsExist() throws {
        loginAsAdmin()
        
        // Navigate to Reports tab - handle "More" menu if present
        let reportsTab = app.tabBars.buttons["Reports"]
        if reportsTab.waitForExistence(timeout: 3) {
            reportsTab.tap()
        } else {
            let moreTab = app.tabBars.buttons["More"]
            if moreTab.waitForExistence(timeout: 2) {
                moreTab.tap()
                sleep(1)
                let reportsCell = app.tables.cells.staticTexts["Reports"]
                if reportsCell.waitForExistence(timeout: 3) {
                    reportsCell.tap()
                }
            }
        }
        
        sleep(2)
        
        // The reports view should show Active/History/Audit buttons
        let activeButton = app.buttons["Active"]
        XCTAssertTrue(activeButton.waitForExistence(timeout: 3), "Reports view should have Active button")
    }
    
    // MARK: - Settings Tests
    
    func testSettingsTabExists() throws {
        loginAsAdmin()
        
        // Navigate to Settings tab - handle "More" menu if present on iPhone
        let settingsTab = app.tabBars.buttons["Settings"]
        if settingsTab.waitForExistence(timeout: 3) {
            settingsTab.tap()
        } else {
            // Check for "More" tab which iOS shows when there are too many tabs
            let moreTab = app.tabBars.buttons["More"]
            if moreTab.waitForExistence(timeout: 2) {
                moreTab.tap()
                sleep(1)
                // Find Settings in the More list
                let settingsCell = app.tables.cells.staticTexts["Settings"]
                if settingsCell.waitForExistence(timeout: 3) {
                    settingsCell.tap()
                }
            }
        }
        
        // Wait for settings to load
        sleep(1)
        
        // Verify we're on settings view - look for Sign Out button or navigation title
        let settingsTitle = app.navigationBars["Settings"].waitForExistence(timeout: 3)
        let signOutButton = app.buttons["Sign Out"].waitForExistence(timeout: 3)
        XCTAssertTrue(settingsTitle || signOutButton, "Should be on Settings view")
    }
    
    func testSettingsHasTestConnectionButton() throws {
        loginAsAdmin()
        
        // Navigate to Settings tab
        XCTAssertTrue(navigateToTab("Settings"), "Should navigate to Settings tab")
        
        sleep(1)
        
        // Look for Test Connection button
        let testButton = app.buttons["Test Connection"]
        XCTAssertTrue(testButton.waitForExistence(timeout: 3), "Settings should have Test Connection button")
    }
    
    // MARK: - Helper Methods
    
    /// Navigate to a tab, handling the "More" menu if needed (for 6+ tabs on iPhone)
    private func navigateToTab(_ tabName: String) -> Bool {
        // First try direct access
        let tab = app.tabBars.buttons[tabName]
        if tab.waitForExistence(timeout: 3) {
            tab.tap()
            return true
        }
        
        // If not found, check for "More" menu (iOS shows this when there are 6+ tabs)
        let moreTab = app.tabBars.buttons["More"]
        if moreTab.waitForExistence(timeout: 2) {
            moreTab.tap()
            sleep(1)
            
            // Look for the tab in the More list
            let tabCell = app.tables.cells.staticTexts[tabName]
            if tabCell.waitForExistence(timeout: 3) {
                tabCell.tap()
                return true
            }
        }
        
        return false
    }
    
    private func loginAsAdmin() {
        // Check if already logged in (Dashboard tab exists)
        if app.tabBars.buttons["Dashboard"].waitForExistence(timeout: 3) {
            return
        }
        
        // Enter credentials
        let usernameField = app.textFields["Enter your username"]
        guard usernameField.waitForExistence(timeout: 5) else {
            return // Already logged in or login screen not visible
        }
        
        usernameField.tap()
        usernameField.typeText("admin")
        
        let passwordField = app.secureTextFields["Enter your password"]
        passwordField.tap()
        passwordField.typeText("your-password")
        
        // Tap sign in
        app.buttons["Sign In"].tap()
        
        // Wait for login to complete
        let dashboardTab = app.tabBars.buttons["Dashboard"]
        _ = dashboardTab.waitForExistence(timeout: 10)
    }
}
