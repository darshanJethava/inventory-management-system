import { connectDb } from '../src/lib/database/mongoose';
import { Product } from '../src/lib/database/models/Product';
import { Sale } from '../src/lib/database/models/Sale';

async function clearData() {
  try {
    await connectDb();
    console.log('Connected to DB');

    console.log('Clearing Products...');
    await Product.deleteMany({});
    
    console.log('Clearing Sales...');
    await Sale.deleteMany({});
    
    console.log('All product and sales data has been successfully deleted.');
    process.exit(0);
  } catch (error) {
    console.error('Error clearing data:', error);
    process.exit(1);
  }
}

clearData();
