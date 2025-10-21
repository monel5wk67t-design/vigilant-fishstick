document.addEventListener('DOMContentLoaded', () => {
  // --- INITIAL DATA ---
  const initialProducts = [];

  // --- STATE ---
  let allProducts = [];
  let currentPage = 'home';
  let selectedCategory = 'All';
  let showBestsellers = false;
  let productToManage = null;

  // --- DOM ELEMENTS ---
  const pages = {
    home: document.getElementById('page-home'),
    dashboard: document.getElementById('page-dashboard'),
    form: document.getElementById('page-form'),
    editProduct: document.getElementById('page-edit-product'),
  };
  const productListContainer = document.getElementById('product-list-container');
  const categoryFilterContainer = document.getElementById('category-filter-container');
  const bestsellersToggle = document.getElementById('bestsellers-toggle');
  const productForm = document.getElementById('product-form');
  const manageModalBackdrop = document.getElementById('manage-modal-backdrop');
  const fullscreenModalBackdrop = document.getElementById('fullscreen-modal-backdrop');
  const editProductListContainer = document.getElementById('edit-product-list-container');

  // --- HELPERS ---
  const formatCurrency = (amount) => new Intl.NumberFormat('id-ID', { style: 'currency', currency: 'IDR', minimumFractionDigits: 0 }).format(amount);
  const formatSoldCount = (count) => (count >= 1000 ? `${(count / 1000).toFixed(1).replace(/\.0$/, '')}K` : count.toLocaleString('id-ID'));

  // --- RENDER FUNCTIONS ---
  const renderCategories = () => {
    const categories = ['All', ...new Set(allProducts.map(p => p.category))];
    categoryFilterContainer.innerHTML = `
      <div class="mb-2 flex items-center gap-2 overflow-x-auto scrollbar-hide">
        ${categories.map(category => `
          <button
            data-category="${category}"
            class="category-button px-3 py-1.5 rounded-md text-sm font-medium transition-colors duration-200 focus:outline-none whitespace-nowrap ${
              selectedCategory === category
                ? 'bg-indigo-600 text-white shadow'
                : 'bg-white text-slate-700 hover:bg-slate-100 border border-slate-200 focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500'
            }"
            aria-pressed="${selectedCategory === category}"
          >
            ${category}
          </button>
        `).join('')}
      </div>
    `;
  };

  const renderProductCard = (product, index) => {
    const discountInfo = product.originalPrice ? `
      <div class="flex items-center gap-2">
        <p class="text-sm text-red-500 line-through">${formatCurrency(product.originalPrice)}</p>
        <span class="text-xs text-red-500 font-bold">| Diskon</span>
      </div>` : '';
    const statsInfo = (product.rating || product.sold) ? `
      <div class="mt-2 pt-2 border-t border-slate-100 flex items-center text-xs sm:text-sm text-slate-500">
        ${product.rating ? `<span class="flex items-center"><span class="text-amber-400 mr-1">★</span>${product.rating.toFixed(1)}</span>` : ''}
        ${product.rating && product.sold ? `<span class="mx-1.5 text-slate-300">|</span>` : ''}
        ${product.sold ? `<span>${formatSoldCount(product.sold)} terjual</span>` : ''}
      </div>` : '';
    const newTag = product.isNew ? `<span class="bg-green-500 text-white text-[10px] sm:text-xs font-semibold px-1.5 py-0.5 sm:px-2 sm:py-1 rounded-full">New</span>` : '';

    return `
      <div class="bg-white rounded-lg shadow-md overflow-hidden group transition-all duration-300 flex flex-col" data-product-id="${product.id}" data-image-index="0">
        <div class="product-image-area relative overflow-hidden aspect-[3/4] cursor-pointer">
          <img src="${product.imageUrls[0]}" alt="${product.name}" class="w-full h-full object-cover transition-transform duration-500" />
          
          <!-- Image Controls: Now hidden by default, visible on group-hover using CSS -->
          <div class="image-controls absolute inset-0 bg-black/10 transition-opacity duration-200 opacity-0 group-hover:opacity-100 flex items-end justify-between p-2">
            ${product.imageUrls.length > 1 ? `
              <div class="flex items-center space-x-2">
                <button data-action="prev-image" class="bg-black/40 text-white w-7 h-7 rounded-full flex items-center justify-center hover:bg-black/60 transition-colors focus:outline-none" aria-label="Previous Image">&#10094;</button>
                <button data-action="next-image" class="bg-black/40 text-white w-7 h-7 rounded-full flex items-center justify-center hover:bg-black/60 transition-colors focus:outline-none" aria-label="Next Image">&#10095;</button>
              </div>` : ''}
            <!-- Explicit Fullscreen button (using new action name to differentiate from main click) -->
            <button data-action="fullscreen-button" class="bg-black/40 text-white w-7 h-7 rounded-full flex items-center justify-center hover:bg-black/60 transition-colors focus:outline-none" aria-label="View Fullscreen">
              <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4 pointer-events-none" fill="none" viewBox="0 0 24 24" stroke="currentColor"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 8V4m0 0h4M4 4l5 5m11-1V4m0 0h-4m4 0l-5 5M4 16v4m0 0h4m-4 0l5-5m11 5v-4m0 0h-4m4 0l-5-5" /></svg>
            </button>
          </div>

          <div class="absolute top-2 right-2 flex items-center gap-1.5">
            ${newTag}
            <span class="bg-indigo-500 text-white text-[10px] sm:text-xs font-semibold px-1.5 py-0.5 sm:px-2 sm:py-1 rounded-full">${product.category}</span>
            <span class="bg-orange-500 text-white text-[10px] sm:text-xs font-semibold px-1.5 py-0.5 sm:px-2 sm:py-1 rounded-full">Bisa COD</span>
          </div>
        </div>
        <div class="p-3 flex flex-col flex-grow">
          <h3 class="text-base sm:text-lg font-semibold text-slate-900 truncate" title="${product.name}">${product.name}</h3>
          <div class="mt-1 mb-3">
            ${discountInfo}
            <p class="text-lg sm:text-xl font-bold text-indigo-600 leading-tight">${formatCurrency(product.price)}</p>
          </div>
          <button class="w-full mt-auto bg-gradient-to-r from-red-500 to-blue-600 text-white py-2 px-4 rounded-md font-semibold text-sm sm:text-base hover:from-red-600 hover:to-blue-700 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:ring-opacity-50 transition-all duration-300 tracking-wide">Lihat</button>
          ${statsInfo}
        </div>
      </div>`;
  };

  const renderProductList = () => {
    let productsToDisplay = [...allProducts];
    if (selectedCategory !== 'All') {
      productsToDisplay = productsToDisplay.filter(p => p.category === selectedCategory);
    }
    if (showBestsellers) {
      productsToDisplay.sort((a, b) => (b.sold || 0) - (a.sold || 0));
    }
    productListContainer.innerHTML = productsToDisplay.map(renderProductCard).join('');
  };

  const renderEditProductList = (query = '') => {
    const lowerQuery = query.toLowerCase().trim();
    const filtered = allProducts.filter(p => p.name.toLowerCase().includes(lowerQuery));
    
    if (filtered.length === 0) {
        editProductListContainer.innerHTML = `
        <div class="text-center p-8 bg-slate-100 rounded-lg">
            <p class="text-slate-600">${query ? `Tidak ada produk yang cocok dengan "${query}".` : 'Mulai cari untuk melihat produk.'}</p>
        </div>`;
        return;
    }

    editProductListContainer.innerHTML = filtered.map(product => `
      <div class="flex items-center justify-between p-3 bg-white rounded-lg border border-slate-200 shadow-sm">
        <div class="flex items-center gap-4 overflow-hidden">
          <img src="${product.imageUrls[0]}" alt="${product.name}" class="w-12 h-12 object-cover rounded-md flex-shrink-0" />
          <div class="overflow-hidden">
            <p class="font-semibold text-slate-800 truncate">${product.name}</p>
            <p class="text-sm text-slate-500">${product.category}</p>
          </div>
        </div>
        <button class="manage-button px-3 py-1.5 rounded-md text-sm font-medium transition-colors duration-200 bg-indigo-100 text-indigo-700 hover:bg-indigo-200 border border-transparent focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500 whitespace-nowrap ml-4" data-id="${product.id}">
          Kelola
        </button>
      </div>
    `).join('');
  };

  const navigateTo = (page) => {
    currentPage = page;
    Object.values(pages).forEach(p => p.classList.add('hidden'));
    if (pages[page]) {
      pages[page].classList.remove('hidden');
    }
    
    // Page-specific setup
    if (page === 'editProduct') {
      document.getElementById('search-product-input').value = '';
      renderEditProductList();
    }
    if (page === 'home') {
        renderCategories();
        renderProductList();
    }
  };

  const openFormFor = (mode, product = null) => {
    productForm.reset();
    const formTitle = document.getElementById('form-title');
    const submitBtn = document.getElementById('form-submit-button');
    const categories = [...new Set(allProducts.map(p => p.category))];
    document.getElementById('category-suggestions').innerHTML = categories.map(c => `<option value="${c}"></option>`).join('');

    if (mode === 'add') {
      formTitle.textContent = 'Tambah Produk Baru';
      submitBtn.textContent = 'Simpan Produk';
      productForm.querySelector('.back-button').dataset.target = 'dashboard';
    } else if (mode === 'edit' && product) {
      formTitle.textContent = 'Edit Produk';
      submitBtn.textContent = 'Simpan Perubahan';
      productForm.querySelector('.back-button').dataset.target = 'editProduct';
      // Populate form
      productForm.id.value = product.id;
      productForm.name.value = product.name;
      productForm.price.value = product.price;
      productForm.originalPrice.value = product.originalPrice || '';
      productForm.category.value = product.category;
      productForm.imageUrls.value = product.imageUrls.join(', ');
      productForm.sold.value = product.sold || '';
      productForm.rating.value = product.rating || '';
      productForm.isNew.checked = !!product.isNew;
    }
    navigateTo('form');
  };

  const showManageModal = (product) => {
    console.log('Showing manage modal for product:', product);
    productToManage = product;
    manageModalBackdrop.querySelector('#manage-modal-content').innerHTML = `
      <h3 class="text-lg font-bold text-slate-900 mb-2">Edit or Delete Product</h3>
      <p class="text-sm text-slate-600 mb-6 truncate">"${product.name}"</p>
      <div class="flex justify-end gap-3">
        <button id="modal-delete-start" class="px-4 py-2 rounded-md text-sm font-medium transition-colors bg-red-100 text-red-700 hover:bg-red-200 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-red-500">Hapus</button>
        <button id="modal-edit" class="px-4 py-2 rounded-md text-sm font-medium transition-colors bg-indigo-600 text-white hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500">Edit</button>
      </div>`;
    manageModalBackdrop.classList.remove('hidden');
  };

  const showDeleteConfirmModal = () => {
     manageModalBackdrop.querySelector('#manage-modal-content').innerHTML = `
        <h3 class="text-lg font-bold text-slate-900 mb-2">Konfirmasi Hapus</h3>
        <p class="text-sm text-slate-600 mb-6">Anda yakin ingin menghapus <strong>"${productToManage.name}"</strong>? Tindakan ini tidak dapat diurungkan.</p>
        <div class="flex justify-end gap-3">
            <button id="modal-cancel-delete" class="px-4 py-2 rounded-md text-sm font-medium transition-colors bg-slate-200 text-slate-800 hover:bg-slate-300 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-slate-500">Batal</button>
            <button id="modal-confirm-delete" class="px-4 py-2 rounded-md text-sm font-medium transition-colors bg-red-600 text-white hover:bg-red-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-red-500">Ya, Hapus</button>
        </div>`;
  };

  const closeModal = () => {
    manageModalBackdrop.classList.add('hidden');
    fullscreenModalBackdrop.classList.add('hidden');
    productToManage = null;
  };

  const showFullscreenModal = (product, startIndex) => {
      let currentIndex = startIndex;
      const renderImage = () => {
        fullscreenModalBackdrop.innerHTML = `
        <div class="relative max-w-4xl max-h-[90vh] w-full flex items-center justify-center" data-id="${product.id}">
            <h2 class="sr-only">${product.name} - Fullscreen View</h2>
            <img src="${product.imageUrls[currentIndex]}" alt="${product.name}" class="max-w-full max-h-full object-contain rounded-lg shadow-2xl" />
            <button data-action="close-fullscreen" class="absolute -top-2 -right-2 sm:top-2 sm:right-2 bg-white text-slate-800 w-10 h-10 rounded-full flex items-center justify-center hover:bg-slate-200 hover:scale-110 transition-all focus:outline-none text-3xl shadow-lg" aria-label="Close Fullscreen">&times;</button>
            ${product.imageUrls.length > 1 ? `
                <button data-action="prev-fullscreen" class="absolute top-1/2 -translate-y-1/2 left-4 bg-black/40 text-white w-12 h-12 rounded-full flex items-center justify-center hover:bg-black/60 transition-colors focus:outline-none text-2xl" aria-label="Previous Image">&#10094;</button>
                <button data-action="next-fullscreen" class="absolute top-1/2 -translate-y-1/2 right-4 bg-black/40 text-white w-12 h-12 rounded-full flex items-center justify-center hover:bg-black/60 transition-colors focus:outline-none text-2xl" aria-label="Next Image">&#10095;</button>
            ` : ''}
        </div>`;
      };

      fullscreenModalBackdrop.addEventListener('click', (e) => {
          const action = e.target.dataset.action;
          if (action === 'prev-fullscreen') {
              currentIndex = (currentIndex - 1 + product.imageUrls.length) % product.imageUrls.length;
              renderImage();
          } else if (action === 'next-fullscreen') {
              currentIndex = (currentIndex + 1) % product.imageUrls.length;
              renderImage();
          }
      });
      renderImage();
      fullscreenModalBackdrop.classList.remove('hidden');
  };

  // --- EVENT HANDLERS ---
  const handleFormSubmit = async (e) => {
    e.preventDefault();
    const formData = new FormData(productForm);
    const id = parseInt(formData.get('id'), 10);
    const productData = {
      name: formData.get('name'),
      price: Number(formData.get('price')),
      originalPrice: Number(formData.get('originalPrice')) || undefined,
      category: formData.get('category'),
      imageUrls: formData.get('imageUrls').split(',').map(url => url.trim()).filter(url => url),
      sold: Number(formData.get('sold')) || undefined,
      rating: Number(formData.get('rating')) || undefined,
      isNew: formData.get('isNew') === 'on',
    };

    try {
      let response;
      if (id) { // Update existing product
        response = await fetch(`/api/products/${id}`, {
          method: 'PUT',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify(productData),
        });
      } else { // Add new product
        response = await fetch('/api/products', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify(productData),
        });
      }

      if (!response.ok) {
        throw new Error(`HTTP error! status: ${response.status}`);
      }

      const result = await response.json();

      if (id) {
        const index = allProducts.findIndex(p => p.id === id);
        if (index !== -1) {
          allProducts[index] = result;
        }
        alert('Produk berhasil diperbarui!');
        navigateTo('editProduct');
      } else {
        allProducts.push(result);
        alert('Produk baru berhasil ditambahkan!');
        navigateTo('dashboard');
      }
    } catch (error) {
      console.error('Error submitting form:', error);
      alert('Gagal menyimpan produk. Silakan coba lagi.');
    }
  };

  const handleDelete = async (productId) => {
    try {
      const response = await fetch(`/api/products/${productId}`, {
        method: 'DELETE',
      });

      if (!response.ok) {
        throw new Error(`HTTP error! status: ${response.status}`);
      }

      allProducts = allProducts.filter(p => p.id !== productId);
      renderEditProductList(document.getElementById('search-product-input').value);
      closeModal();
    } catch (error) {
      console.error('Error deleting product:', error);
      alert('Gagal menghapus produk. Silakan coba lagi.');
    }
  };

  // --- EVENT LISTENERS SETUP ---
  // Main navigation
  document.getElementById('dashboard-link').addEventListener('click', () => navigateTo('dashboard'));
  document.getElementById('nav-add-product').addEventListener('click', () => openFormFor('add'));
  document.getElementById('nav-edit-product').addEventListener('click', () => navigateTo('editProduct'));
  document.body.addEventListener('click', e => {
    const backBtn = e.target.closest('.back-button');
    if (backBtn && backBtn.dataset.target) {
        navigateTo(backBtn.dataset.target);
    }
  });

  // Home page filters
  categoryFilterContainer.addEventListener('click', (e) => {
    if (e.target.matches('.category-button')) {
      selectedCategory = e.target.dataset.category;
      renderCategories();
      renderProductList();
    }
  });
  bestsellersToggle.addEventListener('click', () => {
    showBestsellers = !showBestsellers;
    bestsellersToggle.classList.toggle('bg-indigo-600', showBestsellers);
    bestsellersToggle.classList.toggle('text-white', showBestsellers);
    bestsellersToggle.classList.toggle('shadow', showBestsellers);
    bestsellersToggle.classList.toggle('bg-white', !showBestsellers);
    bestsellersToggle.classList.toggle('text-slate-700', !showBestsellers);
    bestsellersToggle.setAttribute('aria-pressed', showBestsellers);
    renderProductList();
  });

  // Product card interactions
  productListContainer.addEventListener('click', (e) => {
    const card = e.target.closest('[data-product-id]');
    if (!card) return;
    
    const productId = Number(card.dataset.productId);
    const product = allProducts.find(p => p.id === productId);
    let imageIndex = Number(card.dataset.imageIndex);
    const imgElement = card.querySelector('img');

    const action = e.target.dataset.action;
    
    const isControlClick = !!action; 
    const imageArea = card.querySelector('.product-image-area');
    const isImageAreaClick = imageArea && imageArea.contains(e.target);

    if (isImageAreaClick && !isControlClick) {
        showFullscreenModal(product, imageIndex);
        return;
    }

    switch (action) {
      case 'prev-image':
        imageIndex = (imageIndex - 1 + product.imageUrls.length) % product.imageUrls.length;
        card.dataset.imageIndex = imageIndex;
        imgElement.src = product.imageUrls[imageIndex];
        break;
      case 'next-image':
        imageIndex = (imageIndex + 1) % product.imageUrls.length;
        card.dataset.imageIndex = imageIndex;
        imgElement.src = product.imageUrls[imageIndex];
        break;
      case 'fullscreen-button':
        showFullscreenModal(product, imageIndex);
        break;
      default:
        break;
    }
  });

  // Edit page interactions
  document.getElementById('search-product-input').addEventListener('input', e => renderEditProductList(e.target.value));
  editProductListContainer.addEventListener('click', e => {
    console.log('Clicked on editProductListContainer');
    const manageButton = e.target.closest('.manage-button');
    if(manageButton) {
      console.log('Clicked on manage-button');
      const product = allProducts.find(p => p.id === Number(manageButton.dataset.id));
      if (product) {
        console.log('Found product:', product);
        showManageModal(product);
      } else {
        console.log('Product not found for id:', manageButton.dataset.id);
      }
    }
  });
  
  // Modals interactions
  manageModalBackdrop.addEventListener('click', (e) => {
    if (e.target.id === 'manage-modal-backdrop') {
        closeModal();
        return;
    }
    const targetId = e.target.id;
    if (targetId === 'modal-delete-start') showDeleteConfirmModal();
    if (targetId === 'modal-cancel-delete') showManageModal(productToManage);
    if (targetId === 'modal-edit') {
      openFormFor('edit', productToManage);
      closeModal();
    }
    if (targetId === 'modal-confirm-delete') {
      handleDelete(productToManage.id);
    }
  });

  fullscreenModalBackdrop.addEventListener('click', e => {
    if (e.target.id === 'fullscreen-modal-backdrop' || e.target.dataset.action === 'close-fullscreen') {
        closeModal();
    }
  });

  // Form submission
  productForm.addEventListener('submit', handleFormSubmit);

  // --- INITIALIZATION ---
  const init = async () => {
    document.getElementById('footer-year').textContent = new Date().getFullYear();
    
    try {
      const response = await fetch('/api/products');
      if (!response.ok) {
        throw new Error(`HTTP error! status: ${response.status}`);
      }
      const products = await response.json();
      allProducts = products;
    } catch (error) {
      console.error('Error fetching products:', error);
      allProducts = initialProducts; // Fallback to initial data
      alert('Gagal memuat produk dari server. Menampilkan data lokal.');
    }

    renderCategories();
    renderProductList();
  };

  init();
});
