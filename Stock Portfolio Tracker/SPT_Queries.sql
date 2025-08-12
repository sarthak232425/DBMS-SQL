-- ======================================================
-- STOCK PORTFOLIO TRACKER - ANALYSIS QUERIES
-- ======================================================

-- ======================================================
-- 1. List all stocks with their sector and exchange
-- ======================================================
SELECT stock_id, ticker, company_name, sector, exchange
FROM stocks
ORDER BY sector, ticker;

-- ======================================================
-- 2. Show latest available price for each stock
-- ======================================================
SELECT s.ticker, s.company_name, sp.close_price AS latest_price, sp.price_date
FROM stocks s
JOIN stock_prices sp ON s.stock_id = sp.stock_id
WHERE sp.price_date = (
    SELECT MAX(price_date) FROM stock_prices WHERE stock_id = s.stock_id
)
ORDER BY s.ticker;

-- ======================================================
-- 3. List all portfolios with number of trades and creation date
-- ======================================================
SELECT p.portfolio_id, p.portfolio_name, p.created_at, COUNT(t.trade_id) AS trade_count
FROM portfolio p
LEFT JOIN trades t ON p.portfolio_id = t.portfolio_id
GROUP BY p.portfolio_id, p.portfolio_name, p.created_at
ORDER BY p.created_at;

-- ======================================================
-- 4. Show all trades with stock details for a given portfolio (example: portfolio 1)
-- ======================================================
SELECT t.trade_id, t.trade_date, s.ticker, s.company_name, 
       t.trade_type, t.quantity, t.price_per_share, 
       (t.quantity * t.price_per_share) AS total_value
FROM trades t
JOIN stocks s ON t.stock_id = s.stock_id
WHERE t.portfolio_id = 1
ORDER BY t.trade_date DESC;

-- ======================================================
-- 5. Current holdings for each portfolio (from view)
-- ======================================================
SELECT * 
FROM current_holdings
ORDER BY portfolio_id, ticker;

-- ======================================================
-- 6. Portfolio performance summary (from view)
-- ======================================================
SELECT * 
FROM portfolio_performance
ORDER BY current_value DESC;

-- ======================================================
-- 7. Sector exposure for each portfolio (from view)
-- ======================================================
SELECT * 
FROM sector_exposure
ORDER BY portfolio_id, percentage DESC;

-- ======================================================
-- 8. Top 5 most traded stocks across all portfolios
-- ======================================================
SELECT s.ticker, s.company_name, COUNT(t.trade_id) AS total_trades
FROM trades t
JOIN stocks s ON t.stock_id = s.stock_id
GROUP BY s.ticker, s.company_name
ORDER BY total_trades DESC
LIMIT 5;

-- ======================================================
-- 9. Average buy price vs current price for portfolio 1
-- ======================================================
SELECT ticker, avg_buy_price, current_price, 
       ROUND((current_price - avg_buy_price) / avg_buy_price * 100, 2) AS pct_change
FROM current_holdings
WHERE portfolio_id = 1
ORDER BY pct_change DESC;

-- ======================================================
-- 10. Total invested amount and realized sales by portfolio
-- ======================================================
SELECT 
    p.portfolio_id,
    p.portfolio_name,
    (SELECT SUM(quantity * price_per_share) 
     FROM trades 
     WHERE portfolio_id = p.portfolio_id AND trade_type = 'BUY') AS total_invested,
    (SELECT SUM(quantity * price_per_share) 
     FROM trades 
     WHERE portfolio_id = p.portfolio_id AND trade_type = 'SELL') AS realized_sales
FROM portfolio p
ORDER BY total_invested DESC;