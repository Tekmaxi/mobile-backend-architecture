-- Trigger to automatically calculate Profit/Loss on closed simulated trades
-- and update the user's overall portfolio balance.

CREATE OR REPLACE FUNCTION calculate_trade_pl()
RETURNS TRIGGER AS $$
DECLARE
    price_difference DECIMAL;
    total_pl DECIMAL;
BEGIN
    -- Only execute if the trade status changes to 'closed'
    IF NEW.status = 'closed' AND OLD.status != 'closed' THEN
        
        -- Calculate the difference based on trade direction (Long/Short)
        IF NEW.trade_type = 'long' THEN
            price_difference := NEW.exit_price - NEW.entry_price;
        ELSE
            price_difference := NEW.entry_price - NEW.exit_price;
        END IF;

        -- Calculate total P&L including leverage
        total_pl := (price_difference * NEW.position_size) * NEW.leverage;
        
        -- Update the specific trade record with the final P&L
        NEW.profit_loss := total_pl;

        -- Automatically update the user's total wallet balance
        UPDATE user_wallets 
        SET balance = balance + total_pl 
        WHERE user_id = NEW.user_id;
        
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_pl_on_close
BEFORE UPDATE ON trades
FOR EACH ROW
EXECUTE FUNCTION calculate_trade_pl();
