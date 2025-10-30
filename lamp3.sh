#!/bin/bash

# ---
# This script installs Apache, MySQL, and PHP on an Ubuntu server.
# It also configures UFW, sets up a database, and creates the
# necessary index.html, submit_form.php, and search.php files in /var/www/html/.
#
# !! SECURITY WARNING !!
# This script creates a MySQL user with a default password.
# PLEASE CHANGE 'a_strong_password_123!' to a secure, unique password.
# ---

# Define a password for the new MySQL user
# !! CHANGE THIS PASSWORD !!
DB_USER="webuser"
DB_PASS="a_strong_password_123!"
DB_NAME="user_data"
DB_TABLE="users"

# Define web server root directory
WEB_ROOT="/var/www/html"

echo "--- Starting Web Server Setup ---"

# 1. Update package lists
echo "--- Updating package lists... ---"
sudo apt-get update -y

# 2. Install Apache, MySQL, and PHP components
echo "--- Installing Apache, MySQL, and PHP... ---"
# We need php and the php-mysql connector for the form to talk to the database
sudo apt-get install -y apache2 mysql-server php libapache2-mod-php php-mysql

# 3. Configure UFW (Uncomplicated Firewall)
echo "--- Configuring UFW firewall... ---"
# Allow 'Apache Full' profile, which covers port 80 (HTTP) and 443 (HTTPS)
sudo ufw allow 'Apache Full'
echo "Firewall rule for 'Apache Full' added. Enable UFW with 'sudo ufw enable' if not already active."

# 4. Start and enable services
echo "--- Starting and enabling services... ---"
sudo systemctl start apache2
sudo systemctl enable apache2
sudo systemctl start mysql
sudo systemctl enable mysql

# 5. Secure MySQL and set up the database
# We will run SQL commands directly to create the database, user, and table.
echo "--- Setting up MySQL database and user... ---"

# Note: Using -e to execute commands non-interactively.
sudo mysql -e "CREATE DATABASE IF NOT EXISTS $DB_NAME;"
sudo mysql -e "CREATE USER IF NOT EXISTS '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASS';"
sudo mysql -e "GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'localhost';"
sudo mysql -e "FLUSH PRIVILEGES;"

echo "--- Creating database table... ---"
sudo mysql -e "CREATE TABLE IF NOT EXISTS $DB_NAME.$DB_TABLE (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    address VARCHAR(255),
    phone VARCHAR(20),
    submission_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);"

# 6. Create the index.html file (Now with link to search.php)
echo "--- Creating $WEB_ROOT/index.html... ---"
# We use 'EOF' (quoted) to prevent shell expansion of variables like $ in the text
sudo tee "$WEB_ROOT/index.html" > /dev/null << 'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-g">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>User Data Entry</title>
    <!-- Load Tailwind CSS for styling -->
    <script src="https://cdn.tailwindcss.com"></script>
    <script>
        tailwind.config = {
            theme: {
                extend: {
                    fontFamily: {
                        sans: ['Inter', 'sans-serif'],
                    },
                },
            },
        }
    </script>
</head>
<body class="bg-gray-100 font-sans antialiased">
    <div class="flex items-center justify-center min-h-screen">
        <div class="w-full max-w-md p-8 space-y-6 bg-white rounded-xl shadow-lg">
            <h1 class="text-2xl font-bold text-center text-gray-900">Contact Information</h1>
            
            <!-- 
              This form sends data to 'submit_form.php' using the POST method.
              This is more secure than GET as the data is not visible in the URL.
            -->
            <form id="contactForm" action="submit_form.php" method="POST" class="space-y-6">
                <div>
                    <label for="name" class="block text-sm font-medium text-gray-700">Name</label>
                    <input type="text" id="name" name="name" required
                           class="w-full px-3 py-2 mt-1 text-gray-900 border border-gray-300 rounded-md shadow-sm focus:ring-blue-500 focus:border-blue-500">
                </div>
                
                <div>
                    <label for="address" class="block text-sm font-medium text-gray-700">Address</label>
                    <input type="text" id="address" name="address"
                           class="w-full px-3 py-2 mt-1 text-gray-900 border border-gray-300 rounded-md shadow-sm focus:ring-blue-500 focus:border-blue-500">
                </div>
                
                <div>
                    <label for="phone" class="block text-sm font-medium text-gray-700">Phone Number</label>
                    <input type="tel" id="phone" name="phone"
                           class="w-full px-3 py-2 mt-1 text-gray-900 border border-gray-300 rounded-md shadow-sm focus:ring-blue-500 focus:border-blue-500">
                </div>
                
                <div>
                    <button type="submit"
                            class="w-full px-4 py-2 font-medium text-white bg-blue-600 rounded-md shadow-sm hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 transition duration-150 ease-in-out">
                        Submit
                    </button>
                </div>
            </form>

            <!-- Link to search page -->
            <div id="message" class="text-center pt-4 border-t border-gray-200">
                <a href="search.php" class="text-blue-600 hover:underline">
                    Search for a Contact
                </a>
            </div>
        </div>
    </div>
</body>
</html>
EOF

# 7. Create the submit_form.php file
echo "--- Creating $WEB_ROOT/submit_form.php... ---"
# We use an unquoted EOF and escape
# all PHP variables (anything with a $) with a backslash.
sudo tee "$WEB_ROOT/submit_form.php" > /dev/null << EOF
<?php
/*
 * --- Form Submission Handler ---
 * This script connects to the MySQL database and inserts
 * the data submitted from index.html.
 */

// --- DATABASE CONFIGURATION ---
// These variables MUST match the ones set in the setup_webserver.sh script.
\$servername = "localhost";
\$username = "$DB_USER"; 
// !! IMPORTANT: This password is set by the BASH script!
\$password = "$DB_PASS"; 
\$dbname = "$DB_NAME";
\$tablename = "$DB_TABLE";

// --- STYLING FOR THE RESPONSE PAGE ---
echo '
<head>
  <title>Submission Status</title>
  <script src="https://cdn.tailwindcss.com"></script>
  <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
  <style>
    body { font-family: "Inter", sans-serif; }
  </style>
</head>
<body class="bg-gray-100 flex items-center justify-center min-h-screen">
  <div class="w-full max-w-md p-8 text-center bg-white rounded-xl shadow-lg">
';


// --- DATABASE CONNECTION & DATA INSERTION ---

// 1. Create connection
\$conn = new mysqli(\$servername, \$username, \$password, \$dbname);

// 2. Check connection
if (\$conn->connect_error) {
    echo '<h1 class="text-2xl font-bold text-red-600 mb-4">Connection Failed</h1>';
    echo '<p class="text-gray-700">Error: ' . htmlspecialchars(\$conn->connect_error) . '</p>';
} else {
    // 3. Get data from the POST request
    // htmlspecialchars is used to prevent XSS attacks when we echo the data back.
    \$name = \$_POST['name'];
    \$address = \$_POST['address'];
    \$phone = \$_POST['phone'];

    // 4. Prepare and bind the SQL statement to prevent SQL injection
    // Using a prepared statement (?) is much more secure than putting variables directly in the query.
    \$stmt = \$conn->prepare("INSERT INTO \$tablename (name, address, phone) VALUES (?, ?, ?)");
    
    // 'sss' means all three parameters are strings
    \$stmt->bind_param("sss", \$name, \$address, \$phone);

    // 5. Execute the statement and provide feedback
    if (\$stmt->execute()) {
        echo '<h1 class="text-2xl font-bold text-green-600 mb-4">Success!</h1>';
        echo '<p class="text-gray-700 mb-2">New record created successfully.</p>';
        echo '<p class="text-gray-600"><strong>Name:</strong> ' . htmlspecialchars(\$name) . '</p>';
        echo '<p class="text-gray-600"><strong>Address:</strong> ' . htmlspecialchars(\$address) . '</p>';
        echo '<p class="text-gray-600"><strong>Phone:</strong> ' . htmlspecialchars(\$phone) . '</p>';

    } else {
        echo '<h1 class="text-2xl font-bold text-red-600 mb-4">Error</h1>';
        echo '<p class="text-gray-700">Could not create record: ' . htmlspecialchars(\$stmt->error) . '</p>';
    }

    // 6. Close the statement and connection
    \$stmt->close();
    \$conn->close();
}

// --- CLOSE STYLING ---
echo '
    <div class="mt-6">
      <a href="index.html" class="px-4 py-2 font-medium text-white bg-blue-600 rounded-md shadow-sm hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500">
        &larr; Back to Form
      </a>
    </div>
  </div>
</body>
';

?>
EOF

# 8. Create the search.php file
echo "--- Creating $WEB_ROOT/search.php... ---"
sudo tee "$WEB_ROOT/search.php" > /dev/null << EOF
<?php
/*
 * --- Search Handler (VULNERABLE) ---
 * This script displays a search form and queries the database
 * for records matching a name.
 *
 * !! WARNING: FOR EDUCATIONAL PURPOSES ONLY !!
 * This file contains a deliberate SQL injection vulnerability.
 * Do not use this code in a production environment.
 */

// --- DATABASE CONFIGURATION ---
\$servername = "localhost";
\$username = "$DB_USER"; 
\$password = "$DB_PASS"; 
\$dbname = "$DB_NAME";
\$tablename = "$DB_TABLE";

\$search_name = "";
\$results = [];
\$error_message = "";
\$message = ""; // General message

// Check if a search term was submitted
if (isset(\$_POST['search_name'])) {
    \$search_name = \$_POST['search_name']; // User input is directly taken

    // --- DATABASE CONNECTION ---
    \$conn = new mysqli(\$servername, \$username, \$password, \$dbname);

    // Check connection
    if (\$conn->connect_error) {
        \$error_message = "Connection failed: " . htmlspecialchars(\$conn->connect_error);
    } else {
        // !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
        // --- SQL INJECTION VULNERABILITY IS HERE ---
        // !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
        //
        // The user input (\$search_name) is concatenated directly into the SQL query.
        // This is extremely dangerous because an attacker can provide malicious input
        // to change the logic of the query.
        //
        \$sql_query = "SELECT name, address, phone FROM \$tablename WHERE name LIKE '%" . \$search_name . "%'";
        
        // --- HOW TO TEST THE EXPLOIT ---
        // To see all records in the table, enter this into the search box:
        //
        // ' OR 1=1 --
        //
        // The query sent to the database will become:
        // SELECT name, address, phone FROM users WHERE name LIKE '%' OR 1=1 -- %'
        //
        // - The ' closes the first string.
        // - 'OR 1=1' makes the WHERE clause always true.
        // - '--' is a SQL comment, which ignores the rest of the query string.
        //
        // The database will return EVERY row in the table.
        //
        // The *secure* way to do this is with prepared statements,
        // as was done in the previous version of this file.
        //
        // !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!

        \$result_set = \$conn->query(\$sql_query);

        if (\$result_set) {
            if (\$result_set->num_rows > 0) {
                while(\$row = \$result_set->fetch_assoc()) {
                    \$results[] = \$row;
                }
            } else {
                \$message = "No records found matching that name.";
            }
        } else {
            // Show the error to help with debugging the exploit
            \$error_message = "Error in query: " . htmlspecialchars(\$conn->error);
        }
        
        \$conn->close();
    }
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Search Records</title>
    <!-- Load Tailwind CSS for styling -->
    <script src="https://cdn.tailwindcss.com"></script>
    <script>
        tailwind.config = {
            theme: {
                extend: {
                    fontFamily: {
                        sans: ['Inter', 'sans-serif'],
                    },
                },
            },
        }
    </script>
</head>
<body class="bg-gray-100 font-sans antialiased">
    <div class="flex flex-col items-center justify-start min-h-screen pt-10 px-4">
        <div class="w-full max-w-2xl p-8 space-y-6 bg-white rounded-xl shadow-lg">
            <h1 class="text-2xl font-bold text-center text-gray-900">Search Contact Information</h1>
            
            <form id="searchForm" action="search.php" method="POST" class="flex flex-col sm:flex-row space-y-2 sm:space-y-0 sm:space-x-4">
                <div class="flex-grow">
                    <label for="search_name" class="sr-only">Name</label>
                    <input type="text" id="search_name" name="search_name" 
                           placeholder="Enter a name to search..."
                           value="<?php echo htmlspecialchars(\$search_name); ?>"
                           class="w-full px-3 py-2 text-gray-900 border border-gray-300 rounded-md shadow-sm focus:ring-blue-500 focus:border-blue-500">
                </div>
                
                <div>
                    <button type="submit"
                            class="w-full sm:w-auto px-4 py-2 font-medium text-white bg-blue-600 rounded-md shadow-sm hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 transition duration-150 ease-in-out">
                        Search
                    </button>
                </div>
            </form>

            <div class="mt-6 border-t border-gray-200 pt-6">
                <h2 class="text-xl font-semibold text-gray-800 mb-4">Results</h2>

                <?php if (!empty(\$error_message)): ?>
                    <p class="text-center text-red-600 p-3 bg-red-100 rounded-md"><?php echo \$error_message; ?></p>
                <?php endif; ?>

                <?php if (!empty(\$message)): ?>
                    <p class="text-center text-gray-600 p-3 bg-gray-100 rounded-md"><?php echo \$message; ?></p>
                <?php endif; ?>

                <?php if (!empty(\$results)): ?>
                    <ul class="space-y-4 mt-4">
                        <?php foreach (\$results as \$row): ?>
                            <li class="p-4 bg-gray-50 rounded-lg shadow-sm border border-gray-200">
                                <p class="font-bold text-gray-900"><?php echo htmlspecialchars(\$row['name']); ?></p>
                                <p class="text-sm text-gray-600"><?php echo htmlspecialchars(\$row['address']); ?></p>
                                <p class="text-sm text-gray-600"><?php echo htmlspecialchars(\$row['phone']); ?></p>
                            </li>
                        <?php endforeach; ?>
                    </ul>
                <?php endif; ?>
            </div>

            <div class="mt-6 text-center border-t border-gray-200 pt-4">
              <a href="index.html" class="text-blue-600 hover:underline">
                &larr; Back to Entry Form
              </a>
            </div>

        </div>
    </div>
</body>
</html>
EOF

# 9. Set correct permissions
echo "--- Setting permissions on web files... ---"
sudo chown www-data:www-data "$WEB_ROOT/index.html"
sudo chown www-data:www-data "$WEB_ROOT/submit_form.php"
sudo chown www-data:www-data "$WEB_ROOT/search.php"
sudo chmod 644 "$WEB_ROOT/index.html"
sudo chmod 644 "$WEB_ROOT/submit_form.php"
sudo chmod 644 "$WEB_ROOT/search.php"

# 10. Clean up default index.html if it exists
if [ -f "$WEB_ROOT/index.html.dpkg-dist" ]; then
    sudo rm "$WEB_ROOT/index.html.dpkg-dist"
fi
# Also remove the default Apache page if it's in the way
if [ -f "$WEB_ROOT/index.html" ] && [ ! -s "$WEB_ROOT/index.html" ]; then
    # If index.html is the default one, our tee command will overwrite it.
    # But if it's named something else (like index.apache.html), we leave it.
    # The default Apache installation's index.html will be overwritten by our tee command.
    echo "Default Apache index.html replaced."
fi


echo "--- Setup Complete! ---"
echo
echo "Next steps:"
echo "1. !! IMPORTANT: If you haven't, change the DB_PASS variable at the top of this script *before* running it!"
echo "2. Make this script executable: chmod +x setup_webserver.sh"
echo "3. Run the script: sudo ./setup_webserver.sh"
echo "4. Access your form by visiting http://your_server_ip in a browser."


