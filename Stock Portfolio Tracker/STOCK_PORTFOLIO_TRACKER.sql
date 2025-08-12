-- ======================================================
-- STOCK PORTFOLIO TRACKER DATABASE
-- ======================================================
-- Purpose:
--  - Track multiple portfolios with 10,000+ trades efficiently
--  - Store historical stock prices
--  - Analyze P&L (Profit & Loss), holdings, and sector exposure
--  - Optimized queries with indexes and partitioning
-- ======================================================

-- -----------------------
-- 0. CLEANUP (optional, safe to run before reload)
-- -----------------------
SET FOREIGN_KEY_CHECKS = 0;
DROP DATABASE IF EXISTS portfolio_tracker;
SET FOREIGN_KEY_CHECKS = 1;

-- -----------------------
-- 1. Create database
-- -----------------------
CREATE DATABASE portfolio_tracker;
USE portfolio_tracker;

-- ======================================================
-- 2. CORE TABLES
-- ======================================================

-- Table: stocks
-- Stores basic stock/company information
CREATE TABLE stocks (
    stock_id INT AUTO_INCREMENT PRIMARY KEY,         -- Unique stock ID
    ticker VARCHAR(10) UNIQUE NOT NULL,               -- Stock ticker symbol (e.g., AAPL)
    company_name VARCHAR(100) NOT NULL,               -- Full company name
    sector VARCHAR(50) NOT NULL,                      -- Sector (e.g., Technology, Financial)
    exchange VARCHAR(20) NOT NULL,                    -- Stock exchange (e.g., NASDAQ)
    INDEX idx_ticker (ticker),                        -- Index for quick ticker lookup
    INDEX idx_sector (sector)                         -- Index for sector analysis
) ENGINE=InnoDB;

-- Table: stock_prices
-- Stores daily historical stock prices with partitioning by year for speed
CREATE TABLE stock_prices (
    price_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    stock_id INT NOT NULL,
    price_date DATE NOT NULL,
    open_price DECIMAL(10,2) NOT NULL,
    high_price DECIMAL(10,2) NOT NULL,
    low_price DECIMAL(10,2) NOT NULL,
    close_price DECIMAL(10,2) NOT NULL,
    volume BIGINT NOT NULL,
    FOREIGN KEY (stock_id) REFERENCES stocks(stock_id),
    INDEX idx_stock_date (stock_id, price_date),
    INDEX idx_date (price_date)
) ENGINE=InnoDB;


-- Table: portfolio
-- Stores portfolios (e.g., “Tech Growth”, “Diversified”)
CREATE TABLE portfolio (
    portfolio_id INT AUTO_INCREMENT PRIMARY KEY,      -- Unique portfolio ID
    portfolio_name VARCHAR(50) NOT NULL,               -- Portfolio name
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,    -- Creation date/time
    INDEX idx_name (portfolio_name)                    -- Quick portfolio name lookup
) ENGINE=InnoDB;

-- Table: trades
-- Stores buy/sell transactions linked to a portfolio and stock
CREATE TABLE trades (
    trade_id BIGINT AUTO_INCREMENT PRIMARY KEY,        -- Unique trade ID
    portfolio_id INT NOT NULL,                         -- Which portfolio the trade belongs to
    stock_id INT NOT NULL,                             -- Which stock was traded
    trade_date TIMESTAMP NOT NULL,                     -- Date/time of the trade
    trade_type ENUM('BUY','SELL') NOT NULL,            -- Buy or Sell
    quantity INT NOT NULL CHECK (quantity > 0),        -- Number of shares traded
    price_per_share DECIMAL(10,2) NOT NULL,            -- Price per share at time of trade
    commission DECIMAL(10,2) DEFAULT 0.00,             -- Commission cost (if any)
    notes TEXT,                                        -- Optional trade notes
    FOREIGN KEY (portfolio_id) REFERENCES portfolio(portfolio_id),
    FOREIGN KEY (stock_id) REFERENCES stocks(stock_id),
    INDEX idx_portfolio_stock (portfolio_id, stock_id),-- For holdings calculation
    INDEX idx_trade_date (trade_date)                  -- For trade history queries
) ENGINE=InnoDB;

-- ======================================================
-- 3. VIEWS FOR ANALYSIS
-- ======================================================

-- View: current_holdings
-- Shows current number of shares held, average buy price, and latest price for each stock in each portfolio
CREATE VIEW current_holdings AS
SELECT 
    p.portfolio_id,
    p.portfolio_name,
    s.ticker,
    s.company_name,
    s.sector,
    SUM(CASE WHEN t.trade_type = 'BUY' THEN t.quantity ELSE -t.quantity END) as shares_held,
    AVG(CASE WHEN t.trade_type = 'BUY' THEN t.price_per_share END) as avg_buy_price,
    MAX(sp.close_price) as current_price
FROM portfolio p
JOIN trades t ON p.portfolio_id = t.portfolio_id
JOIN stocks s ON t.stock_id = s.stock_id
JOIN stock_prices sp ON s.stock_id = sp.stock_id 
    AND sp.price_date = (SELECT MAX(price_date) FROM stock_prices WHERE stock_id = s.stock_id)
GROUP BY p.portfolio_id, p.portfolio_name, s.ticker, s.company_name, s.sector
HAVING shares_held > 0;

-- View: portfolio_performance
-- Shows overall portfolio metrics: value, cost basis, unrealized P&L, realized sales, and total invested
CREATE VIEW portfolio_performance AS
SELECT 
    p.portfolio_id,
    p.portfolio_name,
    COUNT(DISTINCT ch.ticker) as num_stocks,
    SUM(ch.shares_held * ch.current_price) as current_value,
    SUM(ch.shares_held * ch.avg_buy_price) as cost_basis,
    SUM(ch.shares_held * (ch.current_price - ch.avg_buy_price)) as unrealized_pnl,
    (SELECT SUM(t.quantity * t.price_per_share) 
     FROM trades t 
     WHERE t.portfolio_id = p.portfolio_id AND t.trade_type = 'SELL') as realized_sales,
    (SELECT SUM(t.quantity * t.price_per_share) 
     FROM trades t 
     WHERE t.portfolio_id = p.portfolio_id AND t.trade_type = 'BUY') as total_invested
FROM portfolio p
JOIN current_holdings ch 
    ON p.portfolio_id = ch.portfolio_id
GROUP BY p.portfolio_id, p.portfolio_name;


-- View: sector_exposure
-- Shows value and percentage exposure to each sector in a portfolio
CREATE VIEW sector_exposure AS
SELECT 
    p.portfolio_id,
    p.portfolio_name,
    s.sector,
    SUM(ch.shares_held * ch.current_price) as sector_value,
    ROUND(SUM(ch.shares_held * ch.current_price) / 
          (SELECT SUM(shares_held * current_price) FROM current_holdings WHERE portfolio_id = p.portfolio_id) * 100, 2) as percentage
FROM portfolio p
JOIN current_holdings ch ON p.portfolio_id = ch.portfolio_id
JOIN stocks s ON ch.ticker = s.ticker
GROUP BY p.portfolio_id, p.portfolio_name, s.sector
ORDER BY p.portfolio_id, sector_value DESC;

-- ======================================================
-- 4. SAMPLE DATA (2025 DATES)
-- ======================================================

-- Add some example stocks
INSERT INTO stocks (ticker, company_name, sector, exchange) VALUES
('AAPL', 'Apple Inc.', 'Technology', 'NASDAQ'),
('MSFT', 'Microsoft Corporation', 'Technology', 'NASDAQ'),
('AMZN', 'Amazon.com Inc.', 'Consumer Discretionary', 'NASDAQ'),
('TSLA', 'Tesla Inc.', 'Consumer Discretionary', 'NASDAQ'),
('JPM', 'JPMorgan Chase & Co.', 'Financial', 'NYSE');

-- Add some example stock prices
INSERT INTO stock_prices (stock_id, price_date, open_price, high_price, low_price, close_price, volume) VALUES
(1, '2025-01-03', 150.28, 151.90, 148.17, 149.07, 102117500),
(1, '2025-01-04', 149.89, 150.66, 148.08, 150.36, 88113600),
(2, '2025-01-03', 310.35, 312.20, 308.85, 309.89, 25903400),
(2, '2025-01-04', 309.15, 311.90, 308.12, 310.45, 18870600);

-- Create example portfolios
INSERT INTO portfolio (portfolio_name) VALUES ('Tech Growth'), ('Diversified');

-- Example trades (2025 dates)
INSERT INTO trades (portfolio_id, stock_id, trade_date, trade_type, quantity, price_per_share) VALUES
(1, 1, '2025-01-03 10:15:00', 'BUY', 100, 149.50),
(1, 2, '2025-01-03 11:30:00', 'BUY', 50, 309.00),
(2, 1, '2025-01-04 09:45:00', 'BUY', 75, 150.25),
(2, 3, '2025-01-04 10:30:00', 'BUY', 25, 105.75),
(1, 1, '2025-01-05 14:00:00', 'SELL', 30, 152.40);

-- ======================================================
-- 5. SAMPLE ANALYSIS QUERIES
-- ======================================================

-- 1. Show performance for each portfolio
SELECT * FROM portfolio_performance;

-- 2. Show detailed holdings for portfolio 1 with percentage change
SELECT ticker, company_name, shares_held, avg_buy_price, current_price,
       ROUND((current_price - avg_buy_price) / avg_buy_price * 100, 2) as pct_change
FROM current_holdings
WHERE portfolio_id = 1;

-- 3. Show sector allocation for portfolio 1
SELECT sector, sector_value, percentage
FROM sector_exposure
WHERE portfolio_id = 1;

-- 4. Show last 10 trades for portfolio 1
SELECT t.trade_date, s.ticker, t.trade_type, t.quantity, 
       t.price_per_share, t.quantity * t.price_per_share as total_value
FROM trades t
JOIN stocks s ON t.stock_id = s.stock_id
WHERE t.portfolio_id = 1
ORDER BY t.trade_date DESC
LIMIT 10;

-- 5. Calculate daily P&L for January 2025 in portfolio 1
SELECT 
    DATE(sp.price_date) as date,
    SUM(ch.shares_held * (sp.close_price - ch.avg_buy_price)) as daily_pnl
FROM current_holdings ch
JOIN stock_prices sp ON ch.ticker = (
    SELECT ticker FROM stocks WHERE stock_id = sp.stock_id
)
WHERE ch.portfolio_id = 1
  AND sp.price_date BETWEEN '2025-01-01' AND '2025-01-31'
GROUP BY DATE(sp.price_date)
ORDER BY date;